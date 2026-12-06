-- ============================================================================
-- HELIOS DATA PLATFORM - SERVICE LAYER
-- Script: db/04_service/04_views/01_v_user_role.sql
-- Target Schema: HELIOS_SERVICE
-- Description: Read model joining users with their granted RBAC roles.
--              Queried exclusively through pkg_tapi_user_role (private to
--              HELIOS_SERVICE, never granted to HELIOS_APEX).
-- ============================================================================
CREATE OR REPLACE VIEW helios_service.v_user_role AS
SELECT ur.user_role_id,
       u.user_id,
       u.username,
       u.is_active,
       r.role_id,
       r.role_name,
       r.role_level,
       ur.created_at AS granted_at
  FROM helios_service.user_role_tbl ur
  INNER JOIN helios_service.user_tbl u ON u.user_id = ur.user_id
  INNER JOIN helios_service.role_tbl r ON r.role_id = ur.role_id;

COMMENT ON TABLE  helios_service.v_user_role              IS 'Read model of user-to-role assignments with user status and role name';
COMMENT ON COLUMN helios_service.v_user_role.user_role_id IS 'Surrogate key of the assignment (USER_ROLE_TBL)';
COMMENT ON COLUMN helios_service.v_user_role.user_id      IS 'Surrogate key of the user';
COMMENT ON COLUMN helios_service.v_user_role.username     IS 'Normalized lowercase username';
COMMENT ON COLUMN helios_service.v_user_role.is_active    IS 'Account active flag of the user';
COMMENT ON COLUMN helios_service.v_user_role.role_id      IS 'Surrogate key of the role';
COMMENT ON COLUMN helios_service.v_user_role.role_name    IS 'Normalized uppercase role name';
COMMENT ON COLUMN helios_service.v_user_role.role_level   IS 'Level of the role';
COMMENT ON COLUMN helios_service.v_user_role.granted_at   IS 'Timestamp when the role was granted to the user';
