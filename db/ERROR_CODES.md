# Helios Oracle Custom Error Code Registry

Oracle reserves error codes **`-20000` through `-20999`** for user-defined application errors (`RAISE_APPLICATION_ERROR` / `PRAGMA EXCEPTION_INIT`).

To prevent collisions across schemas and packages, Helios allocates **100 codes per schema** and **20–50 codes per package**. Every error code must be declared in its package's `*_err.pks` specification and registered below.

---

## 1. Schema & Package Range Allocation

| Schema | Schema Range | Package (`*_err.pks`) | Package Range | Used Codes | Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`HELIOS_CORE`** | `-20000` .. `-20099` | `pkg_ember_elt_err` | `-20000` .. `-20049` | `-20001`, `-20010`..`-20015` | Active |
| **`HELIOS_CORE`** | `-20000` .. `-20099` | `pkg_ember_elt_utl_err` | `-20050` .. `-20069` | *(none yet)* | Reserved |
| **`HELIOS_CORE`** | `-20000` .. `-20099` | *Future CORE packages (TAPI, AI)* | `-20070` .. `-20099` | — | Reserve |
| **`HELIOS_SERVICE`** | `-20100` .. `-20199` | `pkg_user_err` | `-20100` .. `-20119` | `-20100`..`-20103`, `-20105` (`-20104` retired) | Active |
| **`HELIOS_SERVICE`** | `-20100` .. `-20199` | `pkg_role_err` | `-20120` .. `-20139` | `-20120` (`-20121`, `-20122` retired) | Active |
| **`HELIOS_SERVICE`** | `-20100` .. `-20199` | `pkg_user_activity_err` | `-20140` .. `-20159` | `-20140` (`-20141` retired) | Active |
| **`HELIOS_SERVICE`** | `-20100` .. `-20199` | `pkg_helios_crypto_err` | `-20160` .. `-20179` | `-20160`..`-20161` | Active |
| **`HELIOS_SERVICE`** | `-20100` .. `-20199` | `pkg_tapi_user_err` | `-20180` .. `-20184` | `-20180` | Active |
| **`HELIOS_SERVICE`** | `-20100` .. `-20199` | `pkg_tapi_role_err` | `-20185` .. `-20189` | `-20185` | Active |
| **`HELIOS_SERVICE`** | `-20100` .. `-20199` | `pkg_tapi_user_role_err` | `-20190` .. `-20194` | *(none yet)* | Reserved |
| **`HELIOS_SERVICE`** | `-20100` .. `-20199` | `pkg_tapi_user_activity_err` | `-20195` .. `-20199` | *(none yet)* | Reserved |
| **`HELIOS_APEX`** | `-20200` .. `-20299` | `pkg_apex_queries_err` | `-20200` .. `-20219` | *(none yet)* | Reserved |
| **`HELIOS_APEX`** | `-20200` .. `-20299` | *Future APEX packages* | `-20220` .. `-20299` | — | Reserve |
| **`HELIOS_STG`** | `-20300` .. `-20399` | *Future STG packages* | `-20300` .. `-20399` | — | Reserve |
| **Platform Reserve** | `-20400` .. `-20999` | *Future modules / integrations* | `-20400` .. `-20999` | — | Reserve |

> **Note:** `-20000` is intentionally unused in application packages because third-party installer scripts (e.g., OraOpenSource Logger `logger_install.sql`) use `-20000` for prerequisite checks.

---

## 2. Detailed Code Catalog

### `HELIOS_CORE.pkg_ember_elt_err` (`-20000` .. `-20049`)

Source: `db/03_core/03_packages/pkg_ember_elt/pkg_ember_elt_err.pks`

| Code | Constant | Named Exception | Description |
| :--- | :--- | :--- | :--- |
| `-20001` | `gc_err_code_unknown_stg` | `e_unknown_staging_table` | Unknown or invalid staging table name passed to ELT helper |
| `-20010` | `gc_err_code_dimensions` | `e_dimensions_failed` | Dimension merge step failed |
| `-20011` | `gc_err_code_generation` | `e_generation_failed` | `FACT_GENERATION` load step failed |
| `-20012` | `gc_err_code_capacity` | `e_capacity_failed` | `FACT_CAPACITY` load step failed |
| `-20013` | `gc_err_code_carbon_intensity` | `e_carbon_intensity_failed` | `FACT_CARBON_INTENSITY` load step failed |
| `-20014` | `gc_err_code_demand` | `e_demand_failed` | `FACT_DEMAND` load step failed |
| `-20015` | `gc_err_code_emissions` | `e_emissions_failed` | `FACT_EMISSIONS` load step failed |

---

### `HELIOS_SERVICE.pkg_user_err` (`-20100` .. `-20119`)

Source: `db/04_service/03_packages/03_logic/pkg_user/pkg_user_err.pks`

| Code | Constant | Named Exception | Description |
| :--- | :--- | :--- | :--- |
| `-20100` | `gc_err_code_invalid_input` | `e_invalid_input` | Missing or malformed input parameter (`username`, `email`, `is_active`) |
| `-20101` | `gc_err_code_weak_password` | `e_weak_password` | Password is NULL or shorter than `gc_min_password_length` |
| `-20102` | `gc_err_code_user_exists` | `e_user_exists` | Username already exists in `USER_TBL` |
| `-20103` | `gc_err_code_email_exists` | `e_email_exists` | Email address is already registered in `USER_TBL` |
| ~~`-20104`~~ | — | — | **Retired.** User not found is now raised by `pkg_tapi_user_err` (`-20180`) |
| `-20105` | `gc_err_code_invalid_creds` | `e_invalid_credentials` | Invalid username/password or inactive account during password change |

---

### `HELIOS_SERVICE.pkg_role_err` (`-20120` .. `-20139`)

Source: `db/04_service/03_packages/03_logic/pkg_role/pkg_role_err.pks`

| Code | Constant | Named Exception | Description |
| :--- | :--- | :--- | :--- |
| `-20120` | `gc_err_code_invalid_input` | `e_invalid_input` | Missing or blank `pi_role_name`, or missing `pi_role_level` (`p_ensure_role`) |
| ~~`-20121`~~ | — | — | **Retired.** Role not found is now raised by `pkg_tapi_role_err` (`-20185`) |
| ~~`-20122`~~ | — | — | **Retired.** User not found is now raised by `pkg_tapi_user_err` (`-20180`) |

---

### `HELIOS_SERVICE.pkg_user_activity_err` (`-20140` .. `-20159`)

Source: `db/04_service/03_packages/03_logic/pkg_user_activity/pkg_user_activity_err.pks`

| Code | Constant | Named Exception | Description |
| :--- | :--- | :--- | :--- |
| `-20140` | `gc_err_code_invalid_input` | `e_invalid_input` | Missing or blank `pi_user_id`, `pi_username`, or `pi_activity_type` |
| ~~`-20141`~~ | — | — | **Retired.** User not found is now raised by `pkg_tapi_user_err` (`-20180`) |

---

### `HELIOS_SERVICE.pkg_helios_crypto_err` (`-20160` .. `-20179`)

Source: `db/04_service/03_packages/02_util/pkg_helios_crypto/pkg_helios_crypto_err.pks`

| Code | Constant | Named Exception | Description |
| :--- | :--- | :--- | :--- |
| `-20160` | `gc_err_code_invalid_input` | `e_invalid_input` | Missing, NULL, or out-of-range cryptographic parameter (`pi_num_bytes`, `pi_password`, `pi_salt`, `pi_iterations`, `pi_key_length`) |
| `-20161` | `gc_err_code_unsupported_algo` | `e_unsupported_algorithm` | Unsupported PBKDF2 algorithm descriptor passed to `f_pbkdf2` |

---

### `HELIOS_SERVICE.pkg_tapi_user_err` (`-20180` .. `-20184`)

Source: `db/04_service/03_packages/01_tapi/pkg_tapi_user/pkg_tapi_user_err.pks`

| Code | Constant | Named Exception | Description |
| :--- | :--- | :--- | :--- |
| `-20180` | `gc_err_code_user_not_found` | `e_user_not_found` | No `USER_TBL` row matches the given username or `user_id` (single SSOT for "user not found" in the SERVICE layer) |

---

### `HELIOS_SERVICE.pkg_tapi_role_err` (`-20185` .. `-20189`)

Source: `db/04_service/03_packages/01_tapi/pkg_tapi_role/pkg_tapi_role_err.pks`

| Code | Constant | Named Exception | Description |
| :--- | :--- | :--- | :--- |
| `-20185` | `gc_err_code_role_not_found` | `e_role_not_found` | No `ROLE_TBL` row matches the given role name |

> **Note:** With the TAPI allocations the `HELIOS_SERVICE` pool (`-20100`..`-20199`) is fully allocated. New SERVICE packages must use free codes inside an existing package range or claim a block from the Platform Reserve.

---

## 3. Rules for Adding New Error Codes

1. Always pick the next free code within your package's allocated range.
2. Define the code constant (`gc_err_code_*`), message constant (`gc_err_msg_*`), named exception (`e_*`), and `PRAGMA EXCEPTION_INIT` inside `<pkg_name>_err.pks`.
3. Never reuse a retired code for a different meaning.
4. Update this file (`db/ERROR_CODES.md`) whenever a new range or error code is added.
