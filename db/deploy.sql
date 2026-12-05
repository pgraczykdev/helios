    SET ECHO ON
    SET SERVEROUTPUT ON
    SET FEEDBACK ON
    WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK;
    
    PROMPT ========================================================================
    PROMPT HELIOS DATABASE DEPLOYMENT: START
    PROMPT ========================================================================
    
    -- ----------------------------------------------------------------------------
    -- STEP 0: ADMINISTRATIVE SETUP (Users, Quotas, System Roles)
    -- ----------------------------------------------------------------------------
    PROMPT [00_ADMIN] 1/8 Creating Helios schemas and assigning roles...
    @@00_admin/01_create_users_and_roles.sql
    
    -- ----------------------------------------------------------------------------
    -- STEP 1: LOGGING INFRASTRUCTURE (OraOpenSource Logger)
    -- ----------------------------------------------------------------------------
    PROMPT [01_LOGGER] 2/8 Setting current schema to HELIOS_LOGGER...
    ALTER SESSION SET CURRENT_SCHEMA = helios_logger;
    
    PROMPT [01_LOGGER] Installing OraOpenSource Logger objects...
    @@01_logger/logger_install.sql
    
    PROMPT [01_LOGGER] Granting logger privileges to CORE, STG, SERVICE, and APEX...
    @@01_logger/grants_for_helios.sql
    
    -- ----------------------------------------------------------------------------
    -- STEP 2: STAGING LAYER (HELIOS_STG)
    -- ----------------------------------------------------------------------------
    PROMPT [02_STG] 3/8 Setting current schema to HELIOS_STG...
    ALTER SESSION SET CURRENT_SCHEMA = helios_stg;

    PROMPT [02_STG] Creating staging landing tables in HELIOS_STG...
    @@02_stg/01_staging_tables.sql
    
    PROMPT [02_STG] Granting staging table access to HELIOS_CORE...
    @@02_stg/02_grants_for_core.sql
    
    -- ----------------------------------------------------------------------------
    -- STEP 3: CORE DWH LAYER (HELIOS_CORE)
    -- ----------------------------------------------------------------------------
    PROMPT [03_CORE] 4/8 Setting current schema to HELIOS_CORE...
    ALTER SESSION SET CURRENT_SCHEMA = helios_core;
    
    PROMPT [03_CORE] Creating private synonyms to STG and LOGGER...
    @@03_core/01_synonyms/01_stg_synonyms.sql
    @@03_core/01_synonyms/02_core_synonyms.sql
    
    PROMPT [03_CORE] Creating Dimension tables (DIM_ENTITY, DIM_SERIES, DIM_PERIOD)...
    @@03_core/02_tables/01_dimensions.sql
    
    PROMPT [03_CORE] Creating Fact tables (FACT_GENERATION, CAPACITY, CI, DEMAND, EMISSIONS)...
    @@03_core/02_tables/02_facts.sql
    
    PROMPT [03_CORE] Compiling pkg_ember_elt constants & error specifications...
    @@03_core/03_packages/pkg_ember_elt/pkg_ember_elt_const.pks
    @@03_core/03_packages/pkg_ember_elt/pkg_ember_elt_err.pks

    PROMPT [03_CORE] Compiling pkg_ember_elt specification...
    @@03_core/03_packages/pkg_ember_elt/pkg_ember_elt.pks

    PROMPT [03_CORE] Compiling pkg_ember_elt_utl constants, error & package specifications...
    @@03_core/03_packages/pkg_ember_elt_utl/pkg_ember_elt_utl_const.pks
    @@03_core/03_packages/pkg_ember_elt_utl/pkg_ember_elt_utl_err.pks
    @@03_core/03_packages/pkg_ember_elt_utl/pkg_ember_elt_utl.pks

    PROMPT [03_CORE] Compiling pkg_ember_elt_utl package body...
    @@03_core/03_packages/pkg_ember_elt_utl/pkg_ember_elt_utl.pkb

    PROMPT [03_CORE] Compiling pkg_ember_elt package body...
    @@03_core/03_packages/pkg_ember_elt/pkg_ember_elt.pkb

    PROMPT [03_CORE] 5/8 Creating SmartDB analytical views...
    @@03_core/04_views/01_analytical_views.sql

    PROMPT [03_CORE] 6/8 Granting view access to HELIOS_APEX...
    @@03_core/04_views/02_grants_for_apex.sql

    -- ----------------------------------------------------------------------------
    -- STEP 4: SERVICE LAYER (HELIOS_SERVICE)
    -- ----------------------------------------------------------------------------
    PROMPT [04_SERVICE] 7/8 Setting current schema to HELIOS_SERVICE...
    ALTER SESSION SET CURRENT_SCHEMA = helios_service;

    PROMPT [04_SERVICE] Creating private synonyms to LOGGER...
    @@04_service/01_synonyms/01_service_synonyms.sql

    PROMPT [04_SERVICE] Creating authentication and RBAC tables...
    @@04_service/02_tables/role_tbl.sql
    @@04_service/02_tables/user_tbl.sql
    @@04_service/02_tables/user_role_tbl.sql
    @@04_service/02_tables/user_activity_tbl.sql

    PROMPT [04_SERVICE] Creating service read-model views (V_USER_ROLE)...
    @@04_service/04_views/01_v_user_role.sql

    PROMPT [04_SERVICE] Compiling Table API (TAPI) constants, error & package specifications...
    @@04_service/03_packages/01_tapi/pkg_tapi_user/pkg_tapi_user_const.pks
    @@04_service/03_packages/01_tapi/pkg_tapi_user/pkg_tapi_user_err.pks
    @@04_service/03_packages/01_tapi/pkg_tapi_user/pkg_tapi_user.pks
    @@04_service/03_packages/01_tapi/pkg_tapi_role/pkg_tapi_role_const.pks
    @@04_service/03_packages/01_tapi/pkg_tapi_role/pkg_tapi_role_err.pks
    @@04_service/03_packages/01_tapi/pkg_tapi_role/pkg_tapi_role.pks
    @@04_service/03_packages/01_tapi/pkg_tapi_user_role/pkg_tapi_user_role_const.pks
    @@04_service/03_packages/01_tapi/pkg_tapi_user_role/pkg_tapi_user_role_err.pks
    @@04_service/03_packages/01_tapi/pkg_tapi_user_role/pkg_tapi_user_role.pks
    @@04_service/03_packages/01_tapi/pkg_tapi_user_activity/pkg_tapi_user_activity_const.pks
    @@04_service/03_packages/01_tapi/pkg_tapi_user_activity/pkg_tapi_user_activity_err.pks
    @@04_service/03_packages/01_tapi/pkg_tapi_user_activity/pkg_tapi_user_activity.pks

    PROMPT [04_SERVICE] Compiling Table API (TAPI) package bodies...
    @@04_service/03_packages/01_tapi/pkg_tapi_user/pkg_tapi_user.pkb
    @@04_service/03_packages/01_tapi/pkg_tapi_role/pkg_tapi_role.pkb
    @@04_service/03_packages/01_tapi/pkg_tapi_user_role/pkg_tapi_user_role.pkb
    @@04_service/03_packages/01_tapi/pkg_tapi_user_activity/pkg_tapi_user_activity.pkb

    PROMPT [04_SERVICE] Compiling pkg_helios_crypto constants, error & package specifications...
    @@04_service/03_packages/02_util/pkg_helios_crypto/pkg_helios_crypto_const.pks
    @@04_service/03_packages/02_util/pkg_helios_crypto/pkg_helios_crypto_err.pks
    @@04_service/03_packages/02_util/pkg_helios_crypto/pkg_helios_crypto.pks

    PROMPT [04_SERVICE] Compiling pkg_helios_crypto package body...
    @@04_service/03_packages/02_util/pkg_helios_crypto/pkg_helios_crypto.pkb

    PROMPT [04_SERVICE] Compiling pkg_user_activity constants, error & package specifications...
    @@04_service/03_packages/03_logic/pkg_user_activity/pkg_user_activity_const.pks
    @@04_service/03_packages/03_logic/pkg_user_activity/pkg_user_activity_err.pks
    @@04_service/03_packages/03_logic/pkg_user_activity/pkg_user_activity.pks

    PROMPT [04_SERVICE] Compiling pkg_user_activity package body...
    @@04_service/03_packages/03_logic/pkg_user_activity/pkg_user_activity.pkb

    PROMPT [04_SERVICE] Compiling pkg_role constants, error & package specifications...
    @@04_service/03_packages/03_logic/pkg_role/pkg_role_const.pks
    @@04_service/03_packages/03_logic/pkg_role/pkg_role_err.pks
    @@04_service/03_packages/03_logic/pkg_role/pkg_role.pks

    PROMPT [04_SERVICE] Compiling pkg_role package body...
    @@04_service/03_packages/03_logic/pkg_role/pkg_role.pkb

    PROMPT [04_SERVICE] Compiling pkg_user constants, error & package specifications...
    @@04_service/03_packages/03_logic/pkg_user/pkg_user_const.pks
    @@04_service/03_packages/03_logic/pkg_user/pkg_user_err.pks
    @@04_service/03_packages/03_logic/pkg_user/pkg_user.pks

    PROMPT [04_SERVICE] Compiling pkg_user package body...
    @@04_service/03_packages/03_logic/pkg_user/pkg_user.pkb

    PROMPT [04_SERVICE] Seeding baseline RBAC roles (ADMIN, VIEWER) and admin user...
    @@04_service/05_seed/01_seed_roles.sql
    @@04_service/05_seed/02_seed_admin_user.sql

    PROMPT [04_SERVICE] Granting service package access to HELIOS_APEX...
    @@04_service/04_grants/01_grants_for_apex.sql

    -- ----------------------------------------------------------------------------
    -- STEP 5: PRESENTATION LAYER (HELIOS_APEX)
    -- ----------------------------------------------------------------------------
    PROMPT [05_APEX] 8/8 Setting current schema to HELIOS_APEX...
    ALTER SESSION SET CURRENT_SCHEMA = helios_apex;

    PROMPT [05_APEX] Creating private synonyms pointing to CORE, SERVICE, and Logger...
    @@05_apex/01_synonyms/01_apex_synonyms.sql

    PROMPT [05_APEX] Compiling pkg_apex_queries constants, error & package specifications...
    @@05_apex/02_packages/pkg_apex_queries/pkg_apex_queries_const.pks
    @@05_apex/02_packages/pkg_apex_queries/pkg_apex_queries_err.pks
    @@05_apex/02_packages/pkg_apex_queries/pkg_apex_queries.pks

    PROMPT [05_APEX] Compiling pkg_apex_queries package body...
    @@05_apex/02_packages/pkg_apex_queries/pkg_apex_queries.pkb

    PROMPT ========================================================================
    PROMPT HELIOS DATABASE DEPLOYMENT: COMPLETED SUCCESSFULLY!
    PROMPT ========================================================================
    PROMPT ------------------------------------------------------------------------