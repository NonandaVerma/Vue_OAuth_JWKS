// opaque token validation interceptor -------------
component {

  function preProcess( event, interceptData ) {

    if(event.getHTTPMethod() == "OPTIONS") return;
    
    var prc = event.getPrivateCollection();
    var path = event.getCurrentRoutedURL();

    // normalize
    path = lcase( path );
    path = reReplace( path, "^/+", "", "all" );
    path = reReplace( path, "/+$", "", "all" );

    if(!len(path) || !path.startsWith("api/")) return;

    var opaquePrefixes = ["api/identity/profile","api/identity/logout"];
    var requiresOpaque = false;

    for (var r in opaquePrefixes){
      if (path.startsWith(r)) {
        requiresOpaque = true;
        break;
      }
    }

    // Not opaque route  so allow
    if (!requiresOpaque){
      return;
    }

    // must have classifier result
    if (!structKeyExists( prc, "auth" ) ) {
      deny(event, "Missing Authorization token");
      return;
    }

   
    // reject JWT on session routes
    if(prc.auth.tokenType != "OPAQUE") {
      deny(event, "JWT not allowed for this endpoint");
      return;
    }
    prc.requiresOpaqueValidation = true; // mark intent only
  }

  private void function deny( event, message ) {
    
    event.setHTTPHeader(statusCode = 401);
    event.renderData(
      type = "json",
      statusCode = 401,
      data = {
        statusCode: 401,
        status : "unauthorized",
        error: message
      }
    );
    // event.abort();
  }

}

