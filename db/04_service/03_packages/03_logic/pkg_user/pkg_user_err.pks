CREATE OR REPLACE PACKAGE helios_service.pkg_user_err AS
    -- ========================================================================
    -- HELIOS DATA PLATFORM - SERVICE LAYER
    -- Package: helios_service.pkg_user_err (Specification Only)
    -- Description: Central definition of custom application exceptions and
    --              Oracle error code mappings (-20100 to -20105, -20104 retired) for user
    --              management and authentication operations.
    -- ========================================================================

    -- Error Codes (Allocated Package Range: -20100 to -20119)
    gc_err_code_invalid_input  CONSTANT PLS_INTEGER := -20100;
    gc_err_code_weak_password  CONSTANT PLS_INTEGER := -20101;
    gc_err_code_user_exists    CONSTANT PLS_INTEGER := -20102;
    gc_err_code_email_exists   CONSTANT PLS_INTEGER := -20103;
    -- -20104 (user_not_found) retired: replaced by pkg_tapi_user_err (-20180).
    gc_err_code_invalid_creds  CONSTANT PLS_INTEGER := -20105;

    -- Standard Error Messages
    gc_err_msg_invalid_input  CONSTANT VARCHAR2(200 CHAR) := 'Invalid or missing required input parameter: ';
    gc_err_msg_weak_password  CONSTANT VARCHAR2(200 CHAR) := 'Password does not meet the minimum length requirement.';
    gc_err_msg_user_exists    CONSTANT VARCHAR2(200 CHAR) := 'Username already exists: ';
    gc_err_msg_email_exists   CONSTANT VARCHAR2(200 CHAR) := 'Email address is already registered: ';
    gc_err_msg_invalid_creds  CONSTANT VARCHAR2(200 CHAR) := 'Invalid username or password.';

    -- Named Exceptions
    e_invalid_input       EXCEPTION;
    e_weak_password       EXCEPTION;
    e_user_exists         EXCEPTION;
    e_email_exists        EXCEPTION;
    e_invalid_credentials EXCEPTION;

    -- Pragma Exception Bindings
    PRAGMA EXCEPTION_INIT(e_invalid_input,       gc_err_code_invalid_input);
    PRAGMA EXCEPTION_INIT(e_weak_password,       gc_err_code_weak_password);
    PRAGMA EXCEPTION_INIT(e_user_exists,         gc_err_code_user_exists);
    PRAGMA EXCEPTION_INIT(e_email_exists,        gc_err_code_email_exists);
    PRAGMA EXCEPTION_INIT(e_invalid_credentials, gc_err_code_invalid_creds);

END pkg_user_err;
/
