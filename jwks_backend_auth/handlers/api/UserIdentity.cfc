component extends="coldbox.system.RestHandler"{

    this.allowedMethods = {
      post = "POST,OPTIONS",  // JWT and opaque exchange,
      profile = "GET,OPTIONS",  // opaque and user session
      logout= "POST,OPTIONS"
    };

    // property name="security" inject="provider:cbSecurity@cbsecurity"
    property name="jwtService"  inject="provider:JwtService@cbsecurity";
    property name="userService" inject="UserService";
    property name="sessionService" inject="SessionService";

    // authenticate user and permissions ( jwt validation and issue opaque token)
    function post( event, rc, prc ) {
      var verifiedIssuer = getSystemSetting("AUTH0_ISSUER");
      try
      {
        // Not recommended to use getPayload() method forces JTI validation although it automatically checks for validation but in our case we are using Auth0 which doesn't include jti by default hence cbSecurity will throw TokenInvalidException ----> // var claims = jwtService.getPayload();

        // Extract bearer token from header ------------------
        var authHeader = trim(event.getHTTPHeader("Authorization", "" ));
        if (!len(authHeader)) {
          throw( type="AuthError", message="Missing Authorization Context");
        }
    
        if(!reFindNoCase("^Bearer\s+\S+$", authHeader)) {
          throw( type="AuthError", message="Invalid authorization context");
        }
        
        var rawToken = authHeader.listLast(" "); 

        if(!len(rawToken)) {
          throw( type="AuthError", message="Missing Authorization Access token");
        }
        
        // Ensure Lucee Server 
        var isLucee = structKeyExists(server, "lucee");
        var isAdobe= structKeyExists(server, "coldfusion");
        if(!isLucee && !isAdobe){
          throw(type="AuthError", message="Unknown CFML engine");
        }

        //  Verify JWT (engine-specific)
        var claims = {};
        if(isLucee){
          claims = verifyJwtRS256( rawToken ); // manual JWKS
        } else {
          claims = jwtService.decode(rawToken); // cbSecurity
        }
        
        // Check issuer
        if (!structKeyExists(claims, "iss") || claims.iss != verifiedIssuer){
          throw(type = "AuthError",message = "Invalid token issuer");
          return ;
        }
   
        // Check audience
        if(!structKeyExists(claims, "aud")){
          throw(type="AuthError",message="Token missing audience");
          return ;
        }

        var audienceToMatch = getSystemSetting("AUTH0_AUDIENCE");
        var audList= isArray(claims.aud) ? arrayToList(claims.aud) : claims.aud; 
        if(!listFindNoCase(audList, audienceToMatch)) {
          throw(type = "AuthError", message= "Invalid token audience");
          return ;
        }

        // Expiration checking
        if (!structKeyExists( claims, "exp")) {
          throw(type="AuthError",message="Token missing expiration");
          return ;
        }
        if(claims.exp <= now()){
          throw(type = "AuthError", message = "Token has expired");
          return ;
        }

        // Required identity
        if(!structKeyExists(claims, "sub") || !len( claims.sub)){
          throw(type= "AuthError", message= "Token missing subject");
          return ;
        }

        // Fetch user details -- already registered or new (from local db)
        var localUser = UserService.syncFromJWT(claims);
        if(!localUser.recordCount){
          throw(
            type= "AuthError",
            message= "Local user sync failed"
          );
        }
        var userId = localUser.id_Pk[1] ;

        // var qToken = SessionService.getTokenForUser( userId );
        // if (qToken.recordCount) {
        //   // Check if opaque token already exists ( if registered user)
        //   var opaqueToken = qToken.opaque_token[1];
        //   var expiresAt= qToken.expires_at[1];
        // } 
        // else {
        //   // if new user then generate opaque token 
        //   var opaqueToken = createUUID() & "-" & dateFormat(now(), "yyyymmdd") & timeFormat(now(), "HHmmss");
        //   var expiryDate  = dateAdd( "h", 8, now() );
        //   var expiresAt   = dateTimeFormat( expiryDate, "yyyy-mm-dd HH:nn:ss" );

        //   SessionService.upsertSessionToken(
        //     userId= userId,
        //     opaqueToken= opaqueToken,
        //     expiresAt= expiresAt
        //   );
        // }

        // if new user registered then create opaque token, if already registered user then update opaque token(single fresh session per user)

        var opaqueToken = createUUID() & "-" & dateFormat(now(), "yyyymmdd") & timeFormat(now(), "HHmmss");
        var expiryDate  = dateAdd( "h", 8, now() );
        var expiresAt   = dateTimeFormat( expiryDate, "yyyy-mm-dd HH:nn:ss" );

        SessionService.upsertSessionToken(
          userId= userId,
          opaqueToken= opaqueToken,
          expiresAt= expiresAt
        );

      
        event.renderData(
          type = "json",
          data = {
            status: "authenticated",
            token_type: "Bearer",
            access_token : opaqueToken,
            expires_at: expiresAt
          }
        );

      } 
      catch ( any e ) {
        // var statusCode = 401; 
        // var testResponse = event.getResponse().setStatusCode( statusCode );
      
        // Authentication failure
        event.setHTTPHeader(statusCode = 401);
        event.renderData(
          type = "json",
          statusCode = 401,
          data = {
            statusCode: 401,
            status: "authentication_failed",
            error: e.message,
            detail: e.detail,
            type: e.type ?: "AuthError"
          }
        );
        event.abort();
      }
    }

    // Verify JWT using JWKS (manual, lucee state)
    private struct function verifyJwtRS256( required string rawToken ) {

      // JWT structure validation
      if(!len(rawToken)) {
        throw(type="AuthError", message="Missing or empty JWT token");
      }

      var parts = rawToken.listToArray(".");
      if (arrayLen(parts) != 3) {
        throw( type="AuthError", message="Invalid JWT format"); //jwt has 3 parts(if use JWE - 5 parts)
      }

      var encodedHeader = parts[1];
      var encodedPayload = parts[2];
      var encodedSignature = parts[3];
      
      // Base64URL decode (Java)------------------
      var Base64 = createObject("java", "java.util.Base64");
      var decoder = Base64.getUrlDecoder();
      var headerJson = "";
      var payloadJson = "";
      try {
        headerJson = toString(decoder.decode(encodedHeader), "UTF-8");
        payloadJson= toString(decoder.decode(encodedPayload), "UTF-8");
      } 
      catch(any e){
        throw(type="AuthError", message="Invalid Base64URL encoding in JWT");
      }

      // JSON parsing ----------------
      var header = {};
      var claims = {};
      try {
        header= deserializeJson(headerJson );
        claims = deserializeJson(payloadJson);
      } 
      catch (any e){
        throw(type="AuthError", message="Invalid JWT JSON content");
      }

      // Header validation------------------
      if(!structKeyExists(header, "alg") || header.alg != "RS256"){
        throw( type="AuthError", message="Unsupported JWT algorithm");
      }
      if(!structKeyExists(header,"kid") || !len(header.kid)){
        throw(type="AuthError", message="JWT header missing kid");
      }

      // Fetch JWKS ------------------------
      var jwksUrl = getSystemSetting("LOCAL_JWKS_URL");
      // try {
      //   // jwksUrl = getSystemSetting("AUTH0_JWKS_URL"); // will replace it with local api 
      //   jwksUrl =  getSystemSetting("LOCAL_JWKS_URL");// local api 
      // }
      // catch(any e){
      //   throw(type="AuthError", message="JWKS URL not configured");
      // }

      var httpService = new http();
      httpService.setUrl( jwksUrl );
      httpService.setMethod( "get" );
      httpService.setTimeout( 10 );

      var jwksResponse = {};
      try {
        jwksResponse = httpService.send().getPrefix();
        // writedump(jwksResponse); abort ;
      } catch (any e){
        throw(type="AuthError", message="Unable to fetch JWKS");
      }

      if(!isJson(jwksResponse.fileContent )){ 
        throw(type="AuthError", message="Invalid JWKS response");
      }

      var jwks = deserializeJson(jwksResponse.fileContent);
      if(!structKeyExists( jwks, "keys" ) || !isArray( jwks.keys ) ) {
        throw( type="AuthError", message="JWKS keys missing");
       
      }

      // Match by kid -----------------------
      var jwk = jwks.keys.filter( function( k ) {
        return structKeyExists( k, "kid") && k.kid == header.kid;
      })[1];

      if (isNull(jwk)){
        throw( type="AuthError", message="Matching JWKS key not found");
      }
      if(!structKeyExists(jwk, "n") || !structKeyExists(jwk, "e")) {
        throw( type="AuthError", message="JWKS key missing modulus or exponent");
      }

      
      var publicKey = jwkToPublicKey(jwk); // Build RSA PublicKey 
      // Verify signature ----------------------
      var Signature = createObject("java", "java.security.Signature" );
      try {
        Signature = Signature.getInstance( "SHA256withRSA" );
        Signature.initVerify( publicKey );

        // JWT signing input should be base64url(header) + "." + base64url(payload)
        var signingInput = encodedHeader & "." & encodedPayload;
        Signature.update(signingInput.getBytes("UTF-8" ));
        // Signature.update(charsetDecode(parts[ 1 ] & "." & parts[ 2 ],"utf-8"));
      } 
      catch(any e){
        throw( type="AuthError", message="Signature verification setup failed");
        return ;
      }

      var valid = false;
      try {
        valid = Signature.verify( decoder.decode(encodedSignature ));
      } 
      catch (any e) {
        throw( type="AuthError", message="Invalid JWT signature encoding");
      }
     
      if (!valid) throw(type="AuthError", message="Invalid JWT signature");

      return claims;
    }

    // Jwks java public key
    private any function jwkToPublicKey( required struct jwk ) {

      if(isNull(jwk) || !isStruct(jwk)) {
        throw(type="AuthError",message="Invalid JWKS key object");
        return ;
      }
      if(!structKeyExists(jwk, "n") || !structKeyExists(jwk, "e")) {
        throw(type="AuthError",  message="JWKS key missing modulus or exponent");
        return ;
      }

      var BigInteger = createObject( "java", "java.math.BigInteger" );
      var Base64 = createObject("java", "java.util.Base64" );
      var decoder= Base64.getUrlDecoder();
      var nBytes = "";
      var eBytes = "";

      try {
        nBytes= decoder.decode(jwk.n);
        eBytes = decoder.decode(jwk.e);
      } 
      catch (any e) {
        throw(type="AuthError", message="Invalid Base64URL encoding in JWKS key");
      }

      // BigInteger conversion---------------------
      var modulus  = "";
      var exponent = "";

      try {
        // signum = 1 forces positive integers
        modulus = BigInteger.init( 1, nBytes );
        exponent= BigInteger.init( 1, eBytes );
      } 
      catch ( any e ) {
        throw(type="AuthError", message="Failed to convert JWKS values to BigInteger");
      }

      // RSA key construction --------------------
      var spec = "";
      var keyFactory = "";

      try {
        spec = createObject("java","java.security.spec.RSAPublicKeySpec").init(modulus, exponent );
        keyFactory = createObject("java","java.security.KeyFactory").getInstance("RSA");
        return keyFactory.generatePublic( spec );
      } 
      catch ( any e ) {
        throw(type="AuthError", message="Failed to generate RSA public key");
        return ;
      }
    }

    // ----------------- OPAQUE TOKEN AND LOGOUT -----------------------------------------------

    // Validate opaque token and user session
    function profile(event, rc, prc){
      try {

        // Only validate when opaque is required
        if(!structKeyExists( prc, "auth")){
          unauthorized(event, "Missing authorization context");
          return;
        }

          var opaqueToken = prc.auth.rawToken;
          var qSession = sessionService.getSessionByToken(opaqueToken); // Validate session

          if(isNull(qSession) || !qSession.recordCount) {
            unauthorized( event, "Invalid session token");
            return ;
          }

          // Expiry check
          if(qSession.expires_at[1] <= now()) {
            sessionService.revokeToken(opaqueToken);
            unauthorized(event, "Session expired");
            return ;
          }

          // Load user
          var userId = qSession.user_id[1];
    
          var qUser= userService.getUserById(userId);

          if(!qUser.recordCount || !qUser.is_active[1] ) {
            unauthorized( event, "User inactive or not found" );
            return ;
          }

          // Load permissions
          var qPerms = userService.getPermissionsForUser( userId );
          var perms  = qPerms.recordCount ? valueArray( qPerms, "permission_name") : [];
          var isAdmin = arrayFindNoCase( perms, "admin:all" ) > 0;

          // Attach auth context
          prc.authContext = {
            user: qUser,
            permissions: perms,
            is_admin: isAdmin,
            message: isAdmin ? "Authenticated as administrator" : "Authenticated as standard user"
          };
        

        // Normal successful response
        event.renderData(
          type = "json",
          statusCode = 200,
          data = {
            USER : [
              {
                email: prc.authContext.user.email,
                is_active: prc.authContext.user.is_active
              }
            ],
            PERMISSIONS : prc.authContext.permissions,
            IS_ADMIN : prc.authContext.is_admin,
            MESSAGE: prc.authContext.message
          }
        );

      }
      catch (any e) {
        event.setHTTPHeader(statusCode = 500);
        event.renderData(
          type = "json",
          statusCode = 500,
          data = {
            status: "error",
            error: "Profile processing failed",
            detail: e.message
          }
        );
        event.abort();
      }
    }

    // Unauthorized opaque token
    private void function unauthorized( event, message ) {
      event.setHTTPHeader(statusCode = 401);
      event.renderData(
        type = "json",
        statusCode = 401,
        data = {
          statusCode: 401,
          status: "unauthorized",
          error: message
        }
      );
      // event.abort();
    }

    // Logout User -- Returns Auth0 logout URL
    function logout( event, rc, prc ) {
      var authHeader = event.getHTTPHeader( "Authorization", "" );
      var opaqueToken = authHeader.listLast(" "); // Extract Bearer token (OPAQUE TOKEN)

      if(len(opaqueToken))  SessionService.revokeToken(opaqueToken); // Revoke token in DB
       
      var auth0Domain = getSystemSetting("AUTH0_LOGOUT_URL");
      var clientId = getSystemSetting("AUTH0_CLIENT_ID");
      var returnTo = getSystemSetting("FRONTEND_BASE_URL");
      prc.logoutUrl= auth0Domain & "?client_id=" & clientId & "&returnTo=" & urlEncodedFormat(returnTo);

      event.renderData(
        type = "json",
        data = { logoutUrl : prc.logoutUrl }
      );
    }
}



