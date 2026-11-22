CREATE OR REPLACE PACKAGE helios_service.pkg_role_err AS
    -- ========================================================================
    -- HELIOS DATA PLATFORM - SERVICE LAYER
    -- Package: helios_service.pkg_role_err (Specification Only)
    -- Description: Central definition of custom application exceptions and
    --              Oracle error code mappings (-20120 to -20122) for RBAC
    --              role management operations.
    -- Standards: Specification-only pattern, explicit CHAR semantics,
    --            uppercase keywords, lowercase identifiers.
    -- ========================================================================

    -- Error Codes (Oracle User-Defined Range: -20120 to -20122)
    gc_err_code_invalid_input  CONSTANT PLS_INTEGER := -20120;
    gc_err_code_role_not_found CONSTANT PLS_INTEGER := -20121;
    gc_err_code_user_not_found CONSTANT PLS_INTEGER := -20122;

    -- Standard Error Messages
    gc_err_msg_invalid_input  CONSTANT VARCHAR2(200 CHAR) := 'Invalid or missing required input parameter: ';
    gc_err_msg_role_not_found CONSTANT VARCHAR2(200 CHAR) := 'Role not found: ';
    gc_err_msg_user_not_found CONSTANT VARCHAR2(200 CHAR) := 'User not found: ';

    -- Named Exceptions
    e_invalid_input  EXCEPTION;
    e_role_not_found EXCEPTION;
    e_user_not_found EXCEPTION;

    -- Pragma Exception Bindings
    PRAGMA EXCEPTION_INIT(e_invalid_input,  -20120);
    PRAGMA EXCEPTION_INIT(e_role_not_found, -20121);
    PRAGMA EXCEPTION_INIT(e_user_not_found, -20122);

END pkg_role_err;
/
