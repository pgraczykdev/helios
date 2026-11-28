-- ============================================================================
-- HELIOS DATA PLATFORM - SERVICE LAYER
-- Script: db/04_service/05_seed/01_seed_roles.sql
-- Target Schema: HELIOS_SERVICE
-- Description: Idempotent seed of baseline RBAC roles (ADMIN, VIEWER).
-- ============================================================================
BEGIN
    helios_service.pkg_role.p_ensure_role(
        pi_role_name => helios_service.pkg_role_const.gc_role_admin,
        pi_commit    => FALSE
    );
    helios_service.pkg_role.p_ensure_role(
        pi_role_name => helios_service.pkg_role_const.gc_role_viewer,
        pi_commit    => FALSE
    );
    COMMIT;
END;
/
