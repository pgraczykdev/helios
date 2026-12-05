CREATE OR REPLACE PACKAGE helios_service.pkg_user_activity_err AS
    -- ========================================================================
    -- HELIOS DATA PLATFORM - SERVICE LAYER
    -- Package: helios_service.pkg_user_activity_err (Specification Only)
    -- Description: Central definition of custom application exceptions and
    --              Oracle error code mappings (-20140) for user
    --              activity auditing operations.
    -- ========================================================================

    -- Error Codes (Allocated Package Range: -20140 to -20159)
    gc_err_code_invalid_input  CONSTANT PLS_INTEGER := -20140;
    -- -20141 (user_not_found) retired: replaced by pkg_tapi_user_err (-20180).

    -- Standard Error Messages
    gc_err_msg_invalid_input  CONSTANT VARCHAR2(200 CHAR) := 'Invalid or missing required input parameter: ';

    -- Named Exceptions
    e_invalid_input  EXCEPTION;

    -- Pragma Exception Bindings
    PRAGMA EXCEPTION_INIT(e_invalid_input,  gc_err_code_invalid_input);

END pkg_user_activity_err;
/
