/**This is your application router.  From here you can controll all the incoming routes to your application.
 https://coldbox.ortusbooks.com/the-basics/routing*/
component {
	function configure(){

		// public api -----------
		get( "/api/echo", "Echo.index" );  // default hit on first load
		get("/api/jwks", "api.Security.jwks");  // Local api --> public keys

		// API secured routes for user identification ----------------
		// for jwt ---- ( Auth0 to opaque)  
		post( "/api/identity/token", "api.UserIdentity.post").append(false);  // jwt validation only 
		options( "/api/identity/token", "Options.index" ).append(false);

		// post( "^/api/identity$", "api.UserIdentity.post" ).append(false);
        // options( "^/api/identity$", "Options.index" );

		// for opaque token ---( protected api)
		// route( "/api/identity/index.cfm/profile").to("api.UserIdentity.profile");
		get( "/api/identity/profile", "api.UserIdentity.profile" );
        options( "/api/identity/profile", "Options.index" ); 
		// options("/api/identity/profile", "Options.index");
       
		// Api secured routes for Logout ------------
		post( "/api/identity/logout", "api.UserIdentity.logout" );
        options( "/api/identity/logout", "Options.index" );

		options( "/api/:any*", "Options.index" ); // global options pre-flight handler

		// get( "/api/identity/logout", "api.UserIdentity.logout" ); // older when access token only

		route( ":handler/:action?" ).end(); // fallback 
	}
}


