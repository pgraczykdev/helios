CREATE OR REPLACE PACKAGE helios_service.pkg_role_err AS
    -- ========================================================================
    -- HELIOS DATA PLATFORM - SERVICE LAYER
    -- Package: helios_service.pkg_role_err (Specification Only)
    -- Description: Central definition of custom application exceptions and
    --              Oracle error code mappings (-20120) for RBAC
    --              role management operations.
    -- ========================================================================

    -- Error Codes (Allocated Package Range: -20120 to -20139)
    gc_err_code_invalid_input  CONSTANT PLS_INTEGER := -20120;
    -- -20121 (role_not_found) retired: replaced by pkg_tapi_role_err (-20185).
    -- -20122 (user_not_found) retired: replaced by pkg_tapi_user_err (-20180).

    -- Standard Error Messages
    gc_err_msg_invalid_input  CONSTANT VARCHAR2(200 CHAR) := 'Invalid or missing required input parameter: ';

    -- Named Exceptions
    e_invalid_input  EXCEPTION;

    -- Pragma Exception Bindings
    PRAGMA EXCEPTION_INIT(e_invalid_input,  gc_err_code_invalid_input);

END pkg_role_err;
/
