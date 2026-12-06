CREATE OR REPLACE PACKAGE helios_service.pkg_role_const AS
    -- ========================================================================
    -- HELIOS DATA PLATFORM - SERVICE LAYER
    -- Package: helios_service.pkg_role_const (Specification Only)
    -- Description: Central repository for RBAC role identifiers.
    -- Documentation: PLDoc / Javadoc standard.
    -- ========================================================================

    -- ------------------------------------------------------------------------
    -- 1. STANDARD APPLICATION ROLES (RBAC)
    -- ------------------------------------------------------------------------
    gc_role_admin        CONSTANT VARCHAR2(50 CHAR) := 'ADMIN';
    gc_role_lvl_admin    CONSTANT NUMBER := 1;

    gc_role_viewer       CONSTANT VARCHAR2(50 CHAR) := 'VIEWER';
    gc_role_lvl_viewer   CONSTANT NUMBER := 100;

END pkg_role_const;
/
