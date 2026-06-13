component singleton accessors="true" hint="storing opaque token in session_tokens"{

    // get existing opaque token for registered user
    function getTokenForUser( required numeric userId ) {
      var registeredOpaqueTokenQry = queryExecute("SELECT opaque_token, expires_at FROM session_tokens 
      WHERE user_id = :uid AND is_active = 1 AND expires_at > NOW() 
      ORDER BY issued_at DESC 
      LIMIT 1", 
      { uid = arguments.userId }, { datasource= "jwks_auth" });
      return registeredOpaqueTokenQry ;
    }

    // Create or rotate opaque token (UPSERT)- Enforces single active session per user
    function upsertSessionToken( required numeric userId, required string opaqueToken, required any expiresAt){
      queryExecute("INSERT INTO session_tokens (user_id, opaque_token, expires_at, is_active) 
      VALUES (:uid, :token, :exp, 1) 
      ON DUPLICATE KEY UPDATE 
      opaque_token = VALUES(opaque_token), expires_at = VALUES(expires_at), is_active = 1 ",
       {
         uid: arguments.userId,
         token: arguments.opaqueToken,
         exp: arguments.expiresAt
       },{ datasource : "jwks_auth" }
      );
    }

    // Validate opaque token for api access ( for interceptor)
    function getSessionByToken(required string opaqueToken){
      var sessionTokenQry = queryExecute("SELECT st.id_Pk AS session_id, st.user_id, st.opaque_token, st.expires_at, 
      u.email, u.is_active FROM session_tokens st 
      INNER JOIN users u ON u.id_Pk = st.user_id 
      WHERE st.opaque_token = :token AND st.is_active = 1 AND st.expires_at > NOW() LIMIT 1",
      { token = arguments.opaqueToken },{ datasource = "jwks_auth" });

      return sessionTokenQry ;
    }

    // revoke opaque token (for logout)
    function revokeToken( required string opaqueToken ) {
        queryExecute("UPDATE session_tokens SET is_active = 0 WHERE opaque_token = :token",
          { token = arguments.opaqueToken },
          { datasource = "jwks_auth" }
        );
    }

}
