CREATE OR REPLACE PACKAGE helios_service.pkg_role_const AS
    -- ========================================================================
    -- HELIOS DATA PLATFORM - SERVICE LAYER
    -- Package: helios_service.pkg_role_const (Specification Only)
    -- Description: Central repository for RBAC role identifiers.
    -- Standards: Specification-only pattern, explicit CHAR semantics,
    --            uppercase keywords, lowercase identifiers.
    -- Documentation: PLDoc / Javadoc standard.
    -- ========================================================================

    -- ------------------------------------------------------------------------
    -- 1. STANDARD APPLICATION ROLES (RBAC)
    -- ------------------------------------------------------------------------
    gc_role_admin        CONSTANT VARCHAR2(50 CHAR) := 'ADMIN';
    gc_role_viewer       CONSTANT VARCHAR2(50 CHAR) := 'VIEWER';

END pkg_role_const;
/
