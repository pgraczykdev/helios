CREATE OR REPLACE PACKAGE helios_service.pkg_user_activity_const AS
    -- ========================================================================
    -- HELIOS DATA PLATFORM - SERVICE LAYER
    -- Package: helios_service.pkg_user_activity_const (Specification Only)
    -- Description: Central Single Source of Truth (SSOT) for all user activity
    --              audit event types persisted in USER_ACTIVITY_TBL.
    -- Standards: Specification-only pattern, explicit CHAR semantics,
    --            uppercase keywords, lowercase identifiers.
    -- Documentation: PLDoc / Javadoc standard.
    -- ========================================================================

    -- ------------------------------------------------------------------------
    -- 1. USER LIFECYCLE & AUTHENTICATION EVENTS
    -- ------------------------------------------------------------------------
    gc_act_register            CONSTANT VARCHAR2(50 CHAR) := 'REGISTER';
    gc_act_login_success       CONSTANT VARCHAR2(50 CHAR) := 'LOGIN_SUCCESS';
    gc_act_login_failed        CONSTANT VARCHAR2(50 CHAR) := 'LOGIN_FAILED';
    gc_act_logout              CONSTANT VARCHAR2(50 CHAR) := 'LOGOUT';
    gc_act_password_changed    CONSTANT VARCHAR2(50 CHAR) := 'PASSWORD_CHANGED';
    gc_act_account_activated   CONSTANT VARCHAR2(50 CHAR) := 'ACCOUNT_ACTIVATED';
    gc_act_account_deactivated CONSTANT VARCHAR2(50 CHAR) := 'ACCOUNT_DEACTIVATED';

    -- ------------------------------------------------------------------------
    -- 2. RBAC ROLE EVENTS
    -- ------------------------------------------------------------------------
    gc_act_role_granted        CONSTANT VARCHAR2(50 CHAR) := 'ROLE_GRANTED';
    gc_act_role_revoked        CONSTANT VARCHAR2(50 CHAR) := 'ROLE_REVOKED';

END pkg_user_activity_const;
/
