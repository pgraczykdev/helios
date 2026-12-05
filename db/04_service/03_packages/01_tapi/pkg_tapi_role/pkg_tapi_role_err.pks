CREATE OR REPLACE PACKAGE helios_service.pkg_tapi_role_err AS
    -- ========================================================================
    -- HELIOS DATA PLATFORM - SERVICE LAYER
    -- Package: helios_service.pkg_tapi_role_err (Specification Only)
    -- Description: Exceptions and Oracle error code mappings for the ROLE_TBL
    --              Table API.
    -- ========================================================================

    -- Error Codes (Allocated Package Range: -20185 to -20189)
    gc_err_code_role_not_found CONSTANT PLS_INTEGER := -20185;

    -- Standard Error Messages
    gc_err_msg_role_not_found CONSTANT VARCHAR2(200 CHAR) := 'Role not found: ';

    -- Named Exceptions
    e_role_not_found EXCEPTION;

    -- Pragma Exception Bindings
    PRAGMA EXCEPTION_INIT(e_role_not_found, gc_err_code_role_not_found);

END pkg_tapi_role_err;
/
