CREATE OR REPLACE PACKAGE helios_service.pkg_helios_crypto AS
    -- ========================================================================
    -- HELIOS DATA PLATFORM - SERVICE LAYER
    -- Package: helios_service.pkg_helios_crypto (Specification)
    -- Description: Reusable cryptographic primitives built on SYS.DBMS_CRYPTO
    --              and UTL_RAW: CSPRNG random bytes, RFC 2898 PBKDF2 key
    --              derivation (HMAC-SHA512 / HMAC-SHA256), and constant-time
    --              RAW buffer comparison.
    -- Documentation: PLDoc / Javadoc standard with @param, @return, @throws.
    -- ========================================================================

    /**
     * Generates cryptographically secure random bytes using DBMS_CRYPTO.RANDOMBYTES.
     *
     * @param  pi_num_bytes Number of random bytes to generate (defaults to 16).
     * @return RAW buffer containing pi_num_bytes cryptographically random bytes.
     * @throws -20160 If pi_num_bytes is NULL or less than or equal to zero.
     */
    FUNCTION f_random_bytes(
        pi_num_bytes IN PLS_INTEGER DEFAULT pkg_helios_crypto_const.gc_default_salt_bytes
    ) RETURN RAW;

    /**
     * Checks whether a given PBKDF2 algorithm descriptor is supported by this package.
     *
     * @param  pi_algo_name Algorithm descriptor (e.g. pbkdf2_hmac_sha512, pbkdf2_hmac_sha256).
     * @return TRUE if the algorithm is supported, FALSE otherwise.
     */
    FUNCTION f_is_supported_pbkdf2_algo(
        pi_algo_name IN VARCHAR2
    ) RETURN BOOLEAN;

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
    ) RETURN RAW;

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
    ) RETURN BOOLEAN;

END pkg_helios_crypto;
/
