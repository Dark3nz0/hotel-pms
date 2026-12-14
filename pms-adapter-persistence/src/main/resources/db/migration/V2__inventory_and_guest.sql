-- V2: inventory (room types, rooms, availability, sellable items, packages) and guest (profiles, companies,
-- loyalty, messaging templates and log).
--
-- Same conventions as V1: uuid ids from the application, tenant_id on every table, composite (tenant_id, id)
-- foreign keys, row-level security on app.tenant_id, no functions or triggers.
-- Allowed exceptions from ADR 0003 used here: EXCLUDE USING gist on date ranges (needs btree_gist).
--
-- Deliberately left for later migrations (they depend on reservations or compliance tables):
--   * guest.survey, guest.digital_checkin, guest.digital_key, guest.service_request, guest.guest_stay_summary
--   * foreign keys from inventory_hold.reservation_id, loyalty_transaction.reservation_id,
--     communication_message.reservation_id (V4), guest_contact.marketing_consent_id (V6),
--     company_profile.fiscal_profile_id and sellable_item.tax_profile_id (V6).
--     Those columns exist now as plain uuid so no data migration is needed later.

-- trusted extensions: can be created by the schema owner role without superuser
create extension if not exists btree_gist;   -- exclusion constraints on uuid + daterange
create extension if not exists pg_trgm;      -- fuzzy guest name search

create schema if not exists inventory;
create schema if not exists guest;

-- ===========================================================================
-- inventory
-- ===========================================================================

create table inventory.room_type (
    id                uuid        primary key,
    tenant_id         uuid        not null references platform.tenant (id),
    property_id       uuid        not null,
    code              text        not null,
    name              text        not null,
    description       text,
    max_adults        smallint    not null check (max_adults >= 1),
    max_children      smallint    not null default 0 check (max_children >= 0),
    max_occupancy     smallint    not null check (max_occupancy >= 1),
    base_capacity     smallint    not null check (base_capacity >= 1),
    bed_config        jsonb       not null default '[]'::jsonb,
    attributes        jsonb       not null default '{}'::jsonb,
    is_active         boolean     not null default true,
    deleted_at        timestamptz,
    created_at        timestamptz not null,
    created_by        text,
    updated_at        timestamptz not null,
    updated_by        text,
    version           integer     not null default 0,
    constraint room_type_tenant_id_uq unique (tenant_id, id),
    constraint room_type_property_code_uq unique (property_id, code),
    constraint room_type_occupancy_ck check (base_capacity <= max_occupancy and max_adults <= max_occupancy),
    foreign key (tenant_id, property_id) references platform.property (tenant_id, id)
);

create table inventory.room_feature (
    id                uuid        primary key,
    tenant_id         uuid        not null references platform.tenant (id),
    code              text        not null,
    name              text        not null,
    constraint room_feature_tenant_id_uq unique (tenant_id, id),
    constraint room_feature_tenant_code_uq unique (tenant_id, code)
);

create table inventory.room (
    id                  uuid        primary key,
    tenant_id           uuid        not null references platform.tenant (id),
    property_id         uuid        not null,
    room_type_id        uuid        not null,
    number              text        not null,
    floor               text,
    building            text,
    housekeeping_status text        not null default 'dirty'
                                    check (housekeeping_status in ('clean', 'dirty', 'inspected')),
    occupancy_status    text        not null default 'vacant'
                                    check (occupancy_status in ('vacant', 'occupied')),
    attributes          jsonb       not null default '{}'::jsonb,
    is_active           boolean     not null default true,
    deleted_at          timestamptz,
    created_at          timestamptz not null,
    created_by          text,
    updated_at          timestamptz not null,
    updated_by          text,
    version             integer     not null default 0,
    constraint room_tenant_id_uq unique (tenant_id, id),
    constraint room_property_number_uq unique (property_id, number),
    foreign key (tenant_id, property_id)  references platform.property (tenant_id, id),
    foreign key (tenant_id, room_type_id) references inventory.room_type (tenant_id, id)
);

create table inventory.room_feature_link (
    tenant_id         uuid        not null,
    room_id           uuid        not null,
    feature_id        uuid        not null,
    primary key (room_id, feature_id),
    foreign key (tenant_id, room_id)    references inventory.room (tenant_id, id),
    foreign key (tenant_id, feature_id) references inventory.room_feature (tenant_id, id)
);

create table inventory.room_connection (
    tenant_id         uuid        not null,
    room_id           uuid        not null,
    connected_room_id uuid        not null,
    primary key (room_id, connected_room_id),
    constraint room_connection_distinct_ck check (room_id <> connected_room_id),
    foreign key (tenant_id, room_id)           references inventory.room (tenant_id, id),
    foreign key (tenant_id, connected_room_id) references inventory.room (tenant_id, id)
);

-- out of order (ooo) and out of service (oos) periods; a room cannot have overlapping periods
create table inventory.out_of_order (
    id                uuid        primary key,
    tenant_id         uuid        not null,
    room_id           uuid        not null,
    period            daterange   not null check (not isempty(period)),
    type              text        not null check (type in ('ooo', 'oos')),
    reason            text,
    created_at        timestamptz not null,
    created_by        text,
    foreign key (tenant_id, room_id) references inventory.room (tenant_id, id),
    constraint out_of_order_no_overlap exclude using gist (room_id with =, period with &&)
);

-- sellable inventory per room type per night. Updates must be conditional, for example:
--   update inventory.availability_daily set sold = sold + :n
--    where property_id = :p and room_type_id = :t and stay_date = :d
--      and sold + held + oo + :n <= total + overbooking_allowance
create table inventory.availability_daily (
    tenant_id             uuid     not null,
    property_id           uuid     not null,
    room_type_id          uuid     not null,
    stay_date             date     not null,
    total                 integer  not null check (total >= 0),
    sold                  integer  not null default 0 check (sold >= 0),
    held                  integer  not null default 0 check (held >= 0),
    oo                    integer  not null default 0 check (oo >= 0),
    overbooking_allowance integer  not null default 0 check (overbooking_allowance >= 0),
    updated_at            timestamptz not null,
    primary key (property_id, room_type_id, stay_date),
    constraint availability_not_oversold_ck check (sold + held + oo <= total + overbooking_allowance),
    foreign key (tenant_id, property_id)  references platform.property (tenant_id, id),
    foreign key (tenant_id, room_type_id) references inventory.room_type (tenant_id, id)
);

-- temporary holds (booking engine, groups). reservation_id gets its foreign key in V4.
create table inventory.inventory_hold (
    id                uuid        primary key,
    tenant_id         uuid        not null,
    property_id       uuid        not null,
    room_type_id      uuid        not null,
    stay              daterange   not null check (not isempty(stay)),
    quantity          integer     not null check (quantity > 0),
    expires_at        timestamptz not null,
    source            text        not null,
    reservation_id    uuid,
    created_at        timestamptz not null,
    created_by        text,
    foreign key (tenant_id, property_id)  references platform.property (tenant_id, id),
    foreign key (tenant_id, room_type_id) references inventory.room_type (tenant_id, id)
);
create index inventory_hold_expires_idx on inventory.inventory_hold (expires_at);

-- non-room products: breakfast, parking, spa, tours. tax_profile_id gets its foreign key in V6.
create table inventory.sellable_item (
    id                uuid        primary key,
    tenant_id         uuid        not null references platform.tenant (id),
    property_id       uuid        not null,
    code              text        not null,
    name              text        not null,
    category          text        not null,
    sat_product_key   text,
    sat_unit_key      text,
    default_price     numeric(19,4) not null default 0 check (default_price >= 0),
    currency          char(3)     not null default 'MXN',
    tax_profile_id    uuid,
    is_active         boolean     not null default true,
    deleted_at        timestamptz,
    created_at        timestamptz not null,
    created_by        text,
    updated_at        timestamptz not null,
    updated_by        text,
    version           integer     not null default 0,
    constraint sellable_item_tenant_id_uq unique (tenant_id, id),
    constraint sellable_item_property_code_uq unique (property_id, code),
    foreign key (tenant_id, property_id) references platform.property (tenant_id, id)
);

create table inventory.package (
    id                uuid        primary key,
    tenant_id         uuid        not null references platform.tenant (id),
    property_id       uuid        not null,
    code              text        not null,
    name              text        not null,
    pricing_type      text        not null check (pricing_type in ('per_person', 'per_room', 'per_stay')),
    is_active         boolean     not null default true,
    deleted_at        timestamptz,
    created_at        timestamptz not null,
    created_by        text,
    updated_at        timestamptz not null,
    updated_by        text,
    version           integer     not null default 0,
    constraint package_tenant_id_uq unique (tenant_id, id),
    constraint package_property_code_uq unique (property_id, code),
    foreign key (tenant_id, property_id) references platform.property (tenant_id, id)
);

create table inventory.package_item (
    id                uuid        primary key,
    tenant_id         uuid        not null,
    package_id        uuid        not null,
    sellable_item_id  uuid        not null,
    quantity          numeric(10,2) not null default 1 check (quantity > 0),
    posting_rule      text        not null default 'daily'
                                  check (posting_rule in ('daily', 'arrival', 'departure', 'once')),
    foreign key (tenant_id, package_id)       references inventory.package (tenant_id, id),
    foreign key (tenant_id, sellable_item_id) references inventory.sellable_item (tenant_id, id),
    constraint package_item_uq unique (package_id, sellable_item_id, posting_rule)
);

create index room_type_property_idx   on inventory.room_type (tenant_id, property_id);
create index room_type_idx            on inventory.room (tenant_id, room_type_id);
create index room_property_idx        on inventory.room (property_id, housekeeping_status);
create index availability_type_idx    on inventory.availability_daily (tenant_id, room_type_id, stay_date);
create index inventory_hold_type_idx  on inventory.inventory_hold (property_id, room_type_id);
create index package_item_item_idx    on inventory.package_item (tenant_id, sellable_item_id);

-- ===========================================================================
-- guest
-- ===========================================================================

create table guest.guest_profile (
    id                uuid        primary key,
    tenant_id         uuid        not null references platform.tenant (id),
    first_name        text        not null,
    last_name         text        not null,
    second_last_name  text,
    date_of_birth     date,
    nationality       char(2),                         -- ISO 3166-1 alpha-2
    language          text        not null default 'es',
    gender            text,
    vip_code          text,
    status            text        not null default 'active'
                                  check (status in ('active', 'blocked', 'merged', 'anonymised')),
    merged_into_id    uuid,
    attributes        jsonb       not null default '{}'::jsonb,
    deleted_at        timestamptz,
    created_at        timestamptz not null,
    created_by        text,
    updated_at        timestamptz not null,
    updated_by        text,
    version           integer     not null default 0,
    constraint guest_profile_tenant_id_uq unique (tenant_id, id),
    constraint guest_profile_merge_fk
        foreign key (tenant_id, merged_into_id) references guest.guest_profile (tenant_id, id),
    constraint guest_profile_merge_ck check (merged_into_id is null or merged_into_id <> id)
);
create index guest_profile_name_idx
    on guest.guest_profile (tenant_id, lower(last_name), lower(first_name));
create index guest_profile_name_trgm_idx
    on guest.guest_profile using gin ((lower(first_name || ' ' || last_name)) gin_trgm_ops);

create table guest.guest_contact (
    id                    uuid    primary key,
    tenant_id             uuid    not null,
    guest_id              uuid    not null,
    type                  text    not null check (type in ('email', 'phone', 'whatsapp')),
    value                 text    not null,
    is_primary            boolean not null default false,
    verified_at           timestamptz,
    marketing_consent_id  uuid,                         -- foreign key to compliance.consent in V6
    created_at            timestamptz not null,
    updated_at            timestamptz not null,
    foreign key (tenant_id, guest_id) references guest.guest_profile (tenant_id, id)
);
create index guest_contact_guest_idx on guest.guest_contact (tenant_id, guest_id);
create index guest_contact_value_idx on guest.guest_contact (tenant_id, type, lower(value));
create unique index guest_contact_primary_uq
    on guest.guest_contact (guest_id, type) where is_primary;

create table guest.guest_address (
    id                uuid        primary key,
    tenant_id         uuid        not null,
    guest_id          uuid        not null,
    type              text        not null check (type in ('home', 'billing', 'work', 'other')),
    street            text,
    exterior_number   text,
    interior_number   text,
    neighborhood      text,
    municipality      text,
    state             text,
    postal_code       text,
    country           char(2),
    created_at        timestamptz not null,
    updated_at        timestamptz not null,
    foreign key (tenant_id, guest_id) references guest.guest_profile (tenant_id, id)
);
create index guest_address_guest_idx on guest.guest_address (tenant_id, guest_id);

-- identity documents. number_encrypted is encrypted by the application; number_hash is a keyed hash for lookup.
create table guest.guest_document (
    id                uuid        primary key,
    tenant_id         uuid        not null,
    guest_id          uuid        not null,
    type              text        not null check (type in ('ine', 'passport', 'driver_license', 'visa', 'other')),
    number_encrypted  bytea       not null,
    number_hash       text        not null,
    issuing_country   char(2),
    expiry_date       date,
    image_ref         text,
    created_at        timestamptz not null,
    created_by        text,
    foreign key (tenant_id, guest_id) references guest.guest_profile (tenant_id, id)
);
create index guest_document_guest_idx on guest.guest_document (tenant_id, guest_id);
create index guest_document_hash_idx  on guest.guest_document (tenant_id, type, number_hash);

create table guest.guest_preference (
    id                uuid        primary key,
    tenant_id         uuid        not null,
    guest_id          uuid        not null,
    code              text        not null,
    value             text        not null,
    source            text        not null default 'staff' check (source in ('staff', 'guest', 'system')),
    updated_at        timestamptz not null,
    foreign key (tenant_id, guest_id) references guest.guest_profile (tenant_id, id),
    constraint guest_preference_uq unique (guest_id, code)
);

create table guest.guest_note (
    id                uuid        primary key,
    tenant_id         uuid        not null,
    guest_id          uuid        not null,
    type              text        not null default 'general',
    text              text        not null,
    visibility        text        not null default 'staff' check (visibility in ('staff', 'management')),
    created_at        timestamptz not null,
    created_by        text,
    foreign key (tenant_id, guest_id) references guest.guest_profile (tenant_id, id)
);
create index guest_note_guest_idx on guest.guest_note (tenant_id, guest_id);

-- companies, travel agencies, OTAs. fiscal_profile_id gets its foreign key in V6.
create table guest.company_profile (
    id                  uuid        primary key,
    tenant_id           uuid        not null references platform.tenant (id),
    type                text        not null check (type in ('company', 'travel_agency', 'ota', 'other')),
    name                text        not null,
    rfc                 text,
    fiscal_profile_id   uuid,
    credit_limit        numeric(19,4) not null default 0 check (credit_limit >= 0),
    payment_terms_days  integer     not null default 0 check (payment_terms_days >= 0),
    commission_pct      numeric(5,2) not null default 0 check (commission_pct between 0 and 100),
    status              text        not null default 'active' check (status in ('active', 'blocked', 'inactive')),
    attributes          jsonb       not null default '{}'::jsonb,
    deleted_at          timestamptz,
    created_at          timestamptz not null,
    created_by          text,
    updated_at          timestamptz not null,
    updated_by          text,
    version             integer     not null default 0,
    constraint company_profile_tenant_id_uq unique (tenant_id, id)
);
create index company_profile_name_idx on guest.company_profile (tenant_id, lower(name));
create index company_profile_rfc_idx  on guest.company_profile (tenant_id, rfc) where rfc is not null;

create table guest.loyalty_program (
    id                uuid        primary key,
    tenant_id         uuid        not null references platform.tenant (id),
    name              text        not null,
    rules             jsonb       not null default '{}'::jsonb,
    is_active         boolean     not null default true,
    created_at        timestamptz not null,
    updated_at        timestamptz not null,
    constraint loyalty_program_tenant_id_uq unique (tenant_id, id)
);

create table guest.loyalty_membership (
    id                uuid        primary key,
    tenant_id         uuid        not null,
    guest_id          uuid        not null,
    program_id        uuid        not null,
    member_number     text        not null,
    tier              text,
    points_balance    bigint      not null default 0 check (points_balance >= 0),
    enrolled_at       timestamptz not null,
    constraint loyalty_membership_tenant_id_uq unique (tenant_id, id),
    constraint loyalty_membership_number_uq unique (program_id, member_number),
    constraint loyalty_membership_guest_uq unique (program_id, guest_id),
    foreign key (tenant_id, guest_id)   references guest.guest_profile (tenant_id, id),
    foreign key (tenant_id, program_id) references guest.loyalty_program (tenant_id, id)
);

-- append-only points ledger; reservation_id gets its foreign key in V4
create table guest.loyalty_transaction (
    id                uuid        primary key,
    tenant_id         uuid        not null,
    membership_id     uuid        not null,
    type              text        not null check (type in ('earn', 'burn', 'adjust', 'expire')),
    points            bigint      not null check (points <> 0),
    reservation_id    uuid,
    at                timestamptz not null,
    created_by        text,
    foreign key (tenant_id, membership_id) references guest.loyalty_membership (tenant_id, id)
);
create index loyalty_transaction_membership_idx on guest.loyalty_transaction (membership_id, at);

create table guest.message_template (
    id                uuid        primary key,
    tenant_id         uuid        not null references platform.tenant (id),
    code              text        not null,
    channel           text        not null check (channel in ('email', 'whatsapp', 'sms')),
    locale            text        not null default 'es-MX',
    subject           text,
    body              text        not null,
    is_active         boolean     not null default true,
    updated_at        timestamptz not null,
    constraint message_template_uq unique (tenant_id, code, channel, locale)
);

-- outbound and inbound messages; reservation_id gets its foreign key in V4
create table guest.communication_message (
    id                  uuid        primary key,
    tenant_id           uuid        not null,
    guest_id            uuid,
    reservation_id      uuid,
    channel             text        not null check (channel in ('email', 'whatsapp', 'sms')),
    direction           text        not null check (direction in ('outbound', 'inbound')),
    template_code       text,
    status              text        not null default 'queued'
                                    check (status in ('queued', 'sent', 'delivered', 'failed', 'received')),
    provider_message_id text,
    sent_at             timestamptz,
    error               text,
    created_at          timestamptz not null,
    foreign key (tenant_id, guest_id) references guest.guest_profile (tenant_id, id)
);
create index communication_message_guest_idx  on guest.communication_message (tenant_id, guest_id, created_at);
create index communication_message_status_idx on guest.communication_message (status) where status in ('queued', 'failed');

create index guest_profile_merged_idx on guest.guest_profile (tenant_id, merged_into_id) where merged_into_id is not null;
create index loyalty_membership_guest_idx on guest.loyalty_membership (tenant_id, guest_id);

-- ===========================================================================
-- row-level security (same expression as V1)
-- ===========================================================================
alter table inventory.room_type            enable row level security;
alter table inventory.room_feature         enable row level security;
alter table inventory.room                 enable row level security;
alter table inventory.room_feature_link    enable row level security;
alter table inventory.room_connection      enable row level security;
alter table inventory.out_of_order         enable row level security;
alter table inventory.availability_daily   enable row level security;
alter table inventory.inventory_hold       enable row level security;
alter table inventory.sellable_item        enable row level security;
alter table inventory.package              enable row level security;
alter table inventory.package_item         enable row level security;
alter table guest.guest_profile            enable row level security;
alter table guest.guest_contact            enable row level security;
alter table guest.guest_address            enable row level security;
alter table guest.guest_document           enable row level security;
alter table guest.guest_preference         enable row level security;
alter table guest.guest_note               enable row level security;
alter table guest.company_profile          enable row level security;
alter table guest.loyalty_program          enable row level security;
alter table guest.loyalty_membership       enable row level security;
alter table guest.loyalty_transaction      enable row level security;
alter table guest.message_template         enable row level security;
alter table guest.communication_message    enable row level security;

create policy tenant_isolation on inventory.room_type          using (tenant_id = nullif(current_setting('app.tenant_id', true), '')::uuid);
create policy tenant_isolation on inventory.room_feature       using (tenant_id = nullif(current_setting('app.tenant_id', true), '')::uuid);
create policy tenant_isolation on inventory.room               using (tenant_id = nullif(current_setting('app.tenant_id', true), '')::uuid);
create policy tenant_isolation on inventory.room_feature_link  using (tenant_id = nullif(current_setting('app.tenant_id', true), '')::uuid);
create policy tenant_isolation on inventory.room_connection    using (tenant_id = nullif(current_setting('app.tenant_id', true), '')::uuid);
create policy tenant_isolation on inventory.out_of_order       using (tenant_id = nullif(current_setting('app.tenant_id', true), '')::uuid);
create policy tenant_isolation on inventory.availability_daily using (tenant_id = nullif(current_setting('app.tenant_id', true), '')::uuid);
create policy tenant_isolation on inventory.inventory_hold     using (tenant_id = nullif(current_setting('app.tenant_id', true), '')::uuid);
create policy tenant_isolation on inventory.sellable_item      using (tenant_id = nullif(current_setting('app.tenant_id', true), '')::uuid);
create policy tenant_isolation on inventory.package            using (tenant_id = nullif(current_setting('app.tenant_id', true), '')::uuid);
create policy tenant_isolation on inventory.package_item       using (tenant_id = nullif(current_setting('app.tenant_id', true), '')::uuid);
create policy tenant_isolation on guest.guest_profile          using (tenant_id = nullif(current_setting('app.tenant_id', true), '')::uuid);
create policy tenant_isolation on guest.guest_contact          using (tenant_id = nullif(current_setting('app.tenant_id', true), '')::uuid);
create policy tenant_isolation on guest.guest_address          using (tenant_id = nullif(current_setting('app.tenant_id', true), '')::uuid);
create policy tenant_isolation on guest.guest_document         using (tenant_id = nullif(current_setting('app.tenant_id', true), '')::uuid);
create policy tenant_isolation on guest.guest_preference       using (tenant_id = nullif(current_setting('app.tenant_id', true), '')::uuid);
create policy tenant_isolation on guest.guest_note             using (tenant_id = nullif(current_setting('app.tenant_id', true), '')::uuid);
create policy tenant_isolation on guest.company_profile        using (tenant_id = nullif(current_setting('app.tenant_id', true), '')::uuid);
create policy tenant_isolation on guest.loyalty_program        using (tenant_id = nullif(current_setting('app.tenant_id', true), '')::uuid);
create policy tenant_isolation on guest.loyalty_membership     using (tenant_id = nullif(current_setting('app.tenant_id', true), '')::uuid);
create policy tenant_isolation on guest.loyalty_transaction    using (tenant_id = nullif(current_setting('app.tenant_id', true), '')::uuid);
create policy tenant_isolation on guest.message_template       using (tenant_id = nullif(current_setting('app.tenant_id', true), '')::uuid);
create policy tenant_isolation on guest.communication_message  using (tenant_id = nullif(current_setting('app.tenant_id', true), '')::uuid);
