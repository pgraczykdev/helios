CREATE OR REPLACE PACKAGE helios_service.pkg_tapi_user_err AS
    -- ========================================================================
    -- HELIOS DATA PLATFORM - SERVICE LAYER
    -- Package: helios_service.pkg_tapi_user_err (Specification Only)
    -- Description: Exceptions and Oracle error code mappings for the USER_TBL
    --              Table API.
    -- ========================================================================

    -- Error Codes (Allocated Package Range: -20180 to -20184)
    gc_err_code_user_not_found CONSTANT PLS_INTEGER := -20180;

    -- Standard Error Messages
    gc_err_msg_user_not_found CONSTANT VARCHAR2(200 CHAR) := 'User not found: ';

    -- Named Exceptions
    e_user_not_found EXCEPTION;

    -- Pragma Exception Bindings
    PRAGMA EXCEPTION_INIT(e_user_not_found, gc_err_code_user_not_found);

END pkg_tapi_user_err;
/
