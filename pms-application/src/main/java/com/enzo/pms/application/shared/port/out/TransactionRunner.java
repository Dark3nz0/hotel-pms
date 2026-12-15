package com.enzo.pms.application.shared.port.out;

import java.util.function.Supplier;

/** Runs work in one transaction, so use cases stay free of framework annotations. */
public interface TransactionRunner {
    <T> T inTransaction(Supplier<T> work);
}
