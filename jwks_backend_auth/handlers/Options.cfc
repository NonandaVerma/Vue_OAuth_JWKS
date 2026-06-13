component extends="coldbox.system.RestHandler" {

  this.allowedMethods = {
		index = "OPTIONS"
	};

  // to by pass cors error but now interceptor created in : interceptors --->CORS.cfc
  function index( event, rc, prc ) {
    event.getResponse()
      .addHeader( "Access-Control-Allow-Origin", "http://localhost:5173" )
      .addHeader( "Access-Control-Allow-Methods", "GET,POST,PUT,DELETE,OPTIONS" )
      .addHeader( "Access-Control-Allow-Headers", "Authorization,Content-Type" )
      .addHeader( "Access-Control-Max-Age", "600" )
      .setStatusCode( 200 )
      .setData( {} );
  }
}