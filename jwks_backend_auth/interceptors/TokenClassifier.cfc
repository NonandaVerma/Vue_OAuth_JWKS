component {

  function preProcess( event, interceptData ) {

    var authHeader = trim(event.getHTTPHeader("Authorization", "" ));  // Read header
   
    if (!len(authHeader)) return;
    
    if(!reFindNoCase("^Bearer\s+\S+$", authHeader)) {
      return;
    }

    var token = listLast(authHeader, " ");

    if(!len(token)) return;

    // Detect token type
    var tokenType ;
    if(listLen( token, "." ) == 3){
      tokenType = "JWT" ;
    }
    else{
      tokenType = "OPAQUE" ;
    }
    
    // Store in prc
    event.getPrivateCollection().auth = {
      tokenType : tokenType,
      rawToken  : token
    };
  }

}

