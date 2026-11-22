CREATE OR REPLACE PACKAGE helios_service.pkg_user_const AS
    -- ========================================================================
    -- HELIOS DATA PLATFORM - SERVICE LAYER
    -- Package: helios_service.pkg_user_const (Specification Only)
    -- Description: Central repository for user authentication, PBKDF2 password
    --              hashing parameters, and email validation regex.
    -- Standards: Specification-only pattern, explicit CHAR semantics,
    --            uppercase keywords, lowercase identifiers.
    -- Documentation: PLDoc / Javadoc standard.
    -- ========================================================================

    -- ------------------------------------------------------------------------
    -- 1. PASSWORD HASHING PARAMETERS (Oracle 23ai/26ai DBMS_CRYPTO.PBKDF2)
    --    Stored format: <algorithm>$<iterations>$<salt_hex>$<hash_hex>
    -- ------------------------------------------------------------------------
    gc_hash_algo_pbkdf2_sha512 CONSTANT VARCHAR2(30 CHAR) := 'pbkdf2_hmac_sha512';
    gc_hash_algo_pbkdf2_sha256 CONSTANT VARCHAR2(30 CHAR) := 'pbkdf2_hmac_sha256';
    gc_hash_delimiter          CONSTANT VARCHAR2(1 CHAR)  := '$';
    gc_pbkdf2_iterations       CONSTANT PLS_INTEGER       := 210000;
    gc_pbkdf2_salt_bytes       CONSTANT PLS_INTEGER       := 16;
    gc_pbkdf2_keylen_bytes     CONSTANT PLS_INTEGER       := 32;
    gc_password_charset        CONSTANT VARCHAR2(20 CHAR) := 'AL32UTF8';
    gc_min_password_length     CONSTANT PLS_INTEGER       := 8;

    -- ------------------------------------------------------------------------
    -- 2. INPUT VALIDATION PATTERNS
    -- ------------------------------------------------------------------------
    gc_email_regex             CONSTANT VARCHAR2(100 CHAR) := '^[a-z0-9._%+-]+@[a-z0-9.-]+\.[a-z]{2,}$';

END pkg_user_const;
/
