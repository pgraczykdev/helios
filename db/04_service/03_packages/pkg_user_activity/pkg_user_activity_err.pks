CREATE OR REPLACE PACKAGE helios_service.pkg_user_activity_err AS
    -- ========================================================================
    -- HELIOS DATA PLATFORM - SERVICE LAYER
    -- Package: helios_service.pkg_user_activity_err (Specification Only)
    -- Description: Central definition of custom application exceptions and
    --              Oracle error code mappings (-20140 to -20141) for user
    --              activity auditing operations.
    -- Standards: Specification-only pattern, explicit CHAR semantics,
    --            uppercase keywords, lowercase identifiers.
    -- ========================================================================

    -- Error Codes (Allocated Package Range: -20140 to -20159)
    gc_err_code_invalid_input  CONSTANT PLS_INTEGER := -20140;
    gc_err_code_user_not_found CONSTANT PLS_INTEGER := -20141;

    -- Standard Error Messages
    gc_err_msg_invalid_input  CONSTANT VARCHAR2(200 CHAR) := 'Invalid or missing required input parameter: ';
    gc_err_msg_user_not_found CONSTANT VARCHAR2(200 CHAR) := 'User not found: ';

    -- Named Exceptions
    e_invalid_input  EXCEPTION;
    e_user_not_found EXCEPTION;

    -- Pragma Exception Bindings
    PRAGMA EXCEPTION_INIT(e_invalid_input,  -20140);
    PRAGMA EXCEPTION_INIT(e_user_not_found, -20141);

END pkg_user_activity_err;
/
