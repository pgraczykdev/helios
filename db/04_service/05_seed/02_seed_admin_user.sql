-- ============================================================================
-- HELIOS DATA PLATFORM - SERVICE LAYER
-- Script: db/04_service/05_seed/02_seed_admin_user.sql
-- Target Schema: HELIOS_SERVICE
-- Description: Idempotent seed of the initial active ADMIN user account.
--              Replace '<YOUR_ADMIN_PASSWORD_HERE>' before execution (or pass
--              via SQLcl substitution variable during automated deployment).
-- ============================================================================
DECLARE
    lc_admin_username CONSTANT helios_service.pkg_user.t_username := 'admin';
    lc_admin_email    CONSTANT helios_service.pkg_user.t_email    := 'your_admin_email@example.com';
    lc_admin_password CONSTANT VARCHAR2(100 CHAR)                 := '<YOUR_ADMIN_PASSWORD_HERE>';
    l_user_id         helios_service.pkg_user.t_user_id;
BEGIN
    IF NOT helios_service.pkg_user.f_user_exists(pi_username => lc_admin_username) THEN
        l_user_id := helios_service.pkg_user.f_register_user(
            pi_username  => lc_admin_username,
            pi_email     => lc_admin_email,
            pi_password  => lc_admin_password,
            pi_role_name => helios_service.pkg_role_const.gc_role_admin,
            pi_is_active => TRUE,
            pi_commit    => FALSE
        );
    ELSE
        helios_service.pkg_role.p_assign_role(
            pi_username  => lc_admin_username,
            pi_role_name => helios_service.pkg_role_const.gc_role_admin,
            pi_commit    => FALSE
        );
    END IF;

    COMMIT;
END;
/
