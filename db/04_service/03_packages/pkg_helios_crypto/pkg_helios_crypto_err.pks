CREATE OR REPLACE PACKAGE helios_service.pkg_helios_crypto_err AS
    -- ========================================================================
    -- HELIOS DATA PLATFORM - SERVICE LAYER
    -- Package: helios_service.pkg_helios_crypto_err (Specification Only)
    -- Description: Central definition of custom application exceptions and
    --              Oracle error code mappings (-20160 to -20161) for
    --              cryptographic primitives in pkg_helios_crypto.
    -- ========================================================================

    -- Error Codes (Allocated Package Range: -20160 to -20179)
    gc_err_code_invalid_input    CONSTANT PLS_INTEGER := -20160;
    gc_err_code_unsupported_algo CONSTANT PLS_INTEGER := -20161;

    -- Standard Error Messages
    gc_err_msg_invalid_input    CONSTANT VARCHAR2(200 CHAR) := 'Invalid or missing cryptographic input parameter: ';
    gc_err_msg_unsupported_algo CONSTANT VARCHAR2(200 CHAR) := 'Unsupported cryptographic algorithm: ';

    -- Named Exceptions
    e_invalid_input         EXCEPTION;
    e_unsupported_algorithm EXCEPTION;

    -- Pragma Exception Bindings
    PRAGMA EXCEPTION_INIT(e_invalid_input,         gc_err_code_invalid_input);
    PRAGMA EXCEPTION_INIT(e_unsupported_algorithm, gc_err_code_unsupported_algo);

END pkg_helios_crypto_err;
/
