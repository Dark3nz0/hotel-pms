package com.enzo.pms.architecture;

import static com.tngtech.archunit.lang.syntax.ArchRuleDefinition.noClasses;
import static com.tngtech.archunit.library.dependencies.SlicesRuleDefinition.slices;

import com.tngtech.archunit.core.importer.ImportOption;
import com.tngtech.archunit.junit.AnalyzeClasses;
import com.tngtech.archunit.junit.ArchTest;
import com.tngtech.archunit.lang.ArchRule;

/** Boundaries of ADR 0001. A failing rule here fails the build. */
@AnalyzeClasses(packages = "com.enzo.pms", importOptions = ImportOption.DoNotIncludeTests.class)
class ArchitectureTest {

    @ArchTest
    static final ArchRule domain_is_pure =
        noClasses().that().resideInAPackage("..domain..")
            .should().dependOnClassesThat().resideInAnyPackage(
                "org.springframework..", "jakarta..", "javax..", "org.hibernate..", "com.rabbitmq..",
                "com.fasterxml..", "org.postgresql..", "..application..", "..adapter..", "..bootstrap..");

    @ArchTest
    static final ArchRule application_depends_only_on_domain =
        noClasses().that().resideInAPackage("..application..")
            .should().dependOnClassesThat().resideInAnyPackage(
                "org.springframework..", "jakarta.persistence..", "org.hibernate..", "com.rabbitmq..",
                "org.postgresql..", "..adapter..", "..bootstrap..");

    @ArchTest
    static final ArchRule adapters_do_not_depend_on_bootstrap =
        noClasses().that().resideInAPackage("..adapter..")
            .should().dependOnClassesThat().resideInAPackage("..bootstrap..");

    @ArchTest
    static final ArchRule adapters_are_independent_of_each_other =
        slices().matching("com.enzo.pms.adapter.(*)..").should().notDependOnEachOther()
            .allowEmptyShould(true);

    /** The testkit is wired only by Spring auto-configuration (profile testkit), never referenced from other code. */
    @ArchTest
    static final ArchRule nothing_depends_on_the_testkit =
        noClasses().that().resideOutsideOfPackage("..adapter.testkit..")
            .should().dependOnClassesThat().resideInAPackage("..adapter.testkit..");
}
