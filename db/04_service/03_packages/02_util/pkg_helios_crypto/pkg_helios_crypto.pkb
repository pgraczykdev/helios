CREATE OR REPLACE PACKAGE BODY helios_service.pkg_helios_crypto AS
    -- ========================================================================
    -- HELIOS DATA PLATFORM - SERVICE LAYER
    -- Package Body: helios_service.pkg_helios_crypto
    -- Description: Implementation of RFC 2898 PBKDF2 (via DBMS_CRYPTO.MAC),
    --              CSPRNG byte generation, and constant-time RAW comparison.
    -- Security: Secrets, passwords, salts, and derived keys are NEVER logged.
    -- ========================================================================

    gc_scope_prefix CONSTANT VARCHAR2(31 CHAR) := LOWER($$PLSQL_UNIT) || '.';

    -- ------------------------------------------------------------------------
    -- PRIVATE HELPER: Resolve DBMS_CRYPTO HMAC algorithm constant
    -- ------------------------------------------------------------------------
    /**
     * Maps a PBKDF2 algorithm descriptor to its underlying DBMS_CRYPTO.HMAC_* constant.
     *
     * @param  pi_algo_name Algorithm descriptor (case-insensitive).
     * @return DBMS_CRYPTO HMAC constant, or NULL if unsupported.
     */
    FUNCTION f_resolve_mac_type(
        pi_algo_name IN VARCHAR2
    ) RETURN PLS_INTEGER IS
    BEGIN
        RETURN CASE LOWER(TRIM(pi_algo_name))
            WHEN pkg_helios_crypto_const.gc_algo_pbkdf2_sha512 THEN DBMS_CRYPTO.HMAC_SH512
            WHEN pkg_helios_crypto_const.gc_algo_pbkdf2_sha256 THEN DBMS_CRYPTO.HMAC_SH256
            ELSE NULL
        END;
    END f_resolve_mac_type;

    -- ------------------------------------------------------------------------
    -- PRIVATE HELPER: Resolve underlying HMAC digest length in bytes
    -- ------------------------------------------------------------------------
    /**
     * Resolves the native output length (in bytes) of the HMAC primitive
     * associated with the given PBKDF2 algorithm descriptor.
     *
     * @param  pi_algo_name Algorithm descriptor (case-insensitive).
     * @return Digest size in bytes (64 for SHA-512, 32 for SHA-256), or NULL if unsupported.
     */
    FUNCTION f_resolve_hash_len(
        pi_algo_name IN VARCHAR2
    ) RETURN PLS_INTEGER IS
    BEGIN
        RETURN CASE LOWER(TRIM(pi_algo_name))
            WHEN pkg_helios_crypto_const.gc_algo_pbkdf2_sha512 THEN pkg_helios_crypto_const.gc_hmac_sha512_bytes
            WHEN pkg_helios_crypto_const.gc_algo_pbkdf2_sha256 THEN pkg_helios_crypto_const.gc_hmac_sha256_bytes
            ELSE NULL
        END;
    END f_resolve_hash_len;

    -- ------------------------------------------------------------------------
    -- 1. FUNCTION f_random_bytes
    -- ------------------------------------------------------------------------
    /**
     * Generates cryptographically secure random bytes using DBMS_CRYPTO.RANDOMBYTES.
     *
     * @param  pi_num_bytes Number of random bytes to generate (defaults to 16).
     * @return RAW buffer containing pi_num_bytes cryptographically random bytes.
     * @throws -20160 If pi_num_bytes is NULL or less than or equal to zero.
     */
    FUNCTION f_random_bytes(
        pi_num_bytes IN PLS_INTEGER DEFAULT pkg_helios_crypto_const.gc_default_salt_bytes
    ) RETURN RAW IS
        lc_scope CONSTANT VARCHAR2(100 CHAR) := gc_scope_prefix || 'f_random_bytes';
    BEGIN
        IF pi_num_bytes IS NULL OR pi_num_bytes <= 0 THEN
            RAISE_APPLICATION_ERROR(
                pkg_helios_crypto_err.gc_err_code_invalid_input,
                pkg_helios_crypto_err.gc_err_msg_invalid_input || 'pi_num_bytes'
            );
        END IF;

        RETURN DBMS_CRYPTO.RANDOMBYTES(number_bytes => pi_num_bytes);
    EXCEPTION
        WHEN OTHERS THEN
            logger.log_error(p_text => 'Failed to generate cryptographic random bytes', p_scope => lc_scope);
            RAISE;
    END f_random_bytes;

    -- ------------------------------------------------------------------------
    -- 2. FUNCTION f_is_supported_pbkdf2_algo
    -- ------------------------------------------------------------------------
    /**
     * Checks whether a given PBKDF2 algorithm descriptor is supported by this package.
     *
     * @param  pi_algo_name Algorithm descriptor (e.g. pbkdf2_hmac_sha512, pbkdf2_hmac_sha256).
     * @return TRUE if the algorithm is supported, FALSE otherwise.
     */
    FUNCTION f_is_supported_pbkdf2_algo(
        pi_algo_name IN VARCHAR2
    ) RETURN BOOLEAN IS
    BEGIN
        RETURN f_resolve_mac_type(pi_algo_name => pi_algo_name) IS NOT NULL;
    END f_is_supported_pbkdf2_algo;

    -- ------------------------------------------------------------------------
    -- 3. FUNCTION f_pbkdf2
    -- ------------------------------------------------------------------------
    /**
     * Derives a cryptographic key from a password and salt according to RFC 2898
     * (PBKDF2) using DBMS_CRYPTO.MAC (HMAC-SHA512 or HMAC-SHA256).
     *
     * @param  pi_password   Plain-text password or passphrase to derive key material from.
     * @param  pi_salt       Cryptographically random salt in RAW format.
     * @param  pi_iterations Positive number of PBKDF2 iterations.
     * @param  pi_key_length Desired output key length in bytes.
     * @param  pi_algo_name  PBKDF2 algorithm descriptor (defaults to pbkdf2_hmac_sha512).
     * @return Derived key material as a RAW buffer of length pi_key_length bytes.
     * @throws -20160 If any required input parameter is NULL or out of valid bounds.
     * @throws -20161 If pi_algo_name is not a supported PBKDF2 algorithm.
     */
    FUNCTION f_pbkdf2(
        pi_password   IN VARCHAR2,
        pi_salt       IN RAW,
        pi_iterations IN PLS_INTEGER DEFAULT pkg_helios_crypto_const.gc_default_pbkdf2_iterations,
        pi_key_length IN PLS_INTEGER DEFAULT pkg_helios_crypto_const.gc_default_keylen_bytes,
        pi_algo_name  IN VARCHAR2    DEFAULT pkg_helios_crypto_const.gc_algo_pbkdf2_sha512
    ) RETURN RAW IS
        lc_scope       CONSTANT VARCHAR2(100 CHAR) := gc_scope_prefix || 'f_pbkdf2';
        l_mac_type     PLS_INTEGER;
        l_hash_len     PLS_INTEGER;
        l_block_count  PLS_INTEGER;
        l_password_raw RAW(32767);
        l_u            RAW(128);
        l_t            RAW(128);
        l_derived_key  RAW(32767);
    BEGIN
        logger.log(p_text => 'START', p_scope => lc_scope);

        IF pi_password IS NULL THEN
            RAISE_APPLICATION_ERROR(
                pkg_helios_crypto_err.gc_err_code_invalid_input,
                pkg_helios_crypto_err.gc_err_msg_invalid_input || 'pi_password'
            );
        END IF;

        IF pi_salt IS NULL OR UTL_RAW.LENGTH(pi_salt) = 0 THEN
            RAISE_APPLICATION_ERROR(
                pkg_helios_crypto_err.gc_err_code_invalid_input,
                pkg_helios_crypto_err.gc_err_msg_invalid_input || 'pi_salt'
            );
        END IF;

        IF pi_iterations IS NULL OR pi_iterations <= 0 THEN
            RAISE_APPLICATION_ERROR(
                pkg_helios_crypto_err.gc_err_code_invalid_input,
                pkg_helios_crypto_err.gc_err_msg_invalid_input || 'pi_iterations'
            );
        END IF;

        IF pi_key_length IS NULL OR pi_key_length <= 0 THEN
            RAISE_APPLICATION_ERROR(
                pkg_helios_crypto_err.gc_err_code_invalid_input,
                pkg_helios_crypto_err.gc_err_msg_invalid_input || 'pi_key_length'
            );
        END IF;

        l_mac_type := f_resolve_mac_type(pi_algo_name => pi_algo_name);
        l_hash_len := f_resolve_hash_len(pi_algo_name => pi_algo_name);

        IF l_mac_type IS NULL OR l_hash_len IS NULL THEN
            RAISE_APPLICATION_ERROR(
                pkg_helios_crypto_err.gc_err_code_unsupported_algo,
                pkg_helios_crypto_err.gc_err_msg_unsupported_algo || NVL(pi_algo_name, 'NULL')
            );
        END IF;

        l_password_raw := UTL_I18N.STRING_TO_RAW(
            data        => pi_password,
            dst_charset => pkg_helios_crypto_const.gc_default_charset
        );

        l_block_count := CEIL(pi_key_length / l_hash_len);

        FOR l_block_idx IN 1 .. l_block_count LOOP
            -- RFC 2898 Section 5.2: U_1 = PRF(Password, Salt || INT_32_BE(i))
            l_u := DBMS_CRYPTO.MAC(
                src => UTL_RAW.CONCAT(
                    pi_salt,
                    UTL_RAW.CAST_FROM_BINARY_INTEGER(
                        n         => l_block_idx,
                        endianess => UTL_RAW.BIG_ENDIAN
                    )
                ),
                typ => l_mac_type,
                key => l_password_raw
            );
            l_t := l_u;

            -- U_j = PRF(Password, U_{j-1}), T_i = U_1 XOR U_2 XOR ... XOR U_c
            FOR l_iter IN 2 .. pi_iterations LOOP
                l_u := DBMS_CRYPTO.MAC(
                    src => l_u,
                    typ => l_mac_type,
                    key => l_password_raw
                );
                l_t := UTL_RAW.BIT_XOR(l_t, l_u);
            END LOOP;

            l_derived_key := UTL_RAW.CONCAT(l_derived_key, l_t);
        END LOOP;

        logger.log(p_text => 'END', p_scope => lc_scope);
        RETURN UTL_RAW.SUBSTR(l_derived_key, 1, pi_key_length);
    EXCEPTION
        WHEN OTHERS THEN
            logger.log_error(p_text => 'PBKDF2 key derivation failed', p_scope => lc_scope);
            RAISE;
    END f_pbkdf2;

    -- ------------------------------------------------------------------------
    -- 4. FUNCTION f_constant_time_equals
    -- ------------------------------------------------------------------------
    /**
     * Compares two RAW buffers in constant time using XOR across all bytes
     * without early exit to mitigate timing side-channel attacks.
     *
     * @param  pi_raw_a First RAW byte buffer.
     * @param  pi_raw_b Second RAW byte buffer.
     * @return TRUE if both buffers are non-null, equal in length, and byte-for-byte identical.
     */
    FUNCTION f_constant_time_equals(
        pi_raw_a IN RAW,
        pi_raw_b IN RAW
    ) RETURN BOOLEAN IS
        l_len_a PLS_INTEGER;
        l_len_b PLS_INTEGER;
        l_xor   RAW(32767);
        lc_zero CONSTANT RAW(1) := HEXTORAW(pkg_helios_crypto_const.gc_zero_byte_hex);
        l_diff  PLS_INTEGER := 0;
    BEGIN
        IF pi_raw_a IS NULL OR pi_raw_b IS NULL THEN
            RETURN FALSE;
        END IF;

        l_len_a := UTL_RAW.LENGTH(pi_raw_a);
        l_len_b := UTL_RAW.LENGTH(pi_raw_b);

        IF l_len_a <> l_len_b THEN
            RETURN FALSE;
        END IF;

        l_xor := UTL_RAW.BIT_XOR(pi_raw_a, pi_raw_b);

        FOR l_idx IN 1 .. l_len_a LOOP
            IF UTL_RAW.SUBSTR(l_xor, l_idx, 1) <> lc_zero THEN
                l_diff := 1;
            END IF;
        END LOOP;

        RETURN l_diff = 0;
    END f_constant_time_equals;

END pkg_helios_crypto;
/
