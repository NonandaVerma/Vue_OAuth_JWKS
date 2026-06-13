component {
  // interceptor to by pass cors errors and other network errors
  function preProcess( event, interceptData ) {

    // if(event.getHTTPMethod() == "OPTIONS") return;  // may block headers in options.cfc 

    event.getResponse()
      .addHeader("Access-Control-Allow-Origin", "http://localhost:5173")
      .addHeader("Access-Control-Allow-Headers", "Authorization,Content-Type")
      .addHeader("Access-Control-Allow-Methods", "GET,POST,PUT,DELETE,OPTIONS")
      .addHeader( "Access-Control-Allow-Credentials", "false" );
  }

}
