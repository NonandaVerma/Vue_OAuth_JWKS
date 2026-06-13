component extends="coldbox.system.EventHandler" {

    function onInvalidHTTPMethod( event, rc, prc ) {
      event.setHTTPHeader( statusCode = 405, statusText = "Method Not Allowed" )
      .renderData( type = "json",
        data = {
          error: true,
          type: "method_not_allowed",
          message: "Invalid HTTP method for this endpoint"
        }
      );
    }

    function onAuthenticationFailure( event, rc, prc ) {
      event
      .setHTTPHeader( statusCode = 401, statusText = "Unauthorized" )
      .renderData( type = "json",
        data = {
          error: true,
          type: "authentication_failed",
          message: "Authentication required"
        }
      );
    }

    function onAuthorizationFailure( event, rc, prc ) {
      event
      .setHTTPHeader( statusCode = 403, statusText = "Forbidden" )
      .renderData( type = "json",
        data = {
          error  : true,
          type: "authorization_failed",
          message: "You are not authorized to access this resource"
        }
      );
    }

    function onInvalidEvent( event, rc, prc ) {
      event.setHTTPHeader( statusCode = 404 )
      .renderData(
        type = "json",
        data = {
          error   : true,
          type    : "invalid_event",
          message : "Endpoint not found"
        }
      );
    }

    function onException( event, rc, prc ) {
      var e = prc.exception;

      event.setHTTPHeader( statusCode = 500 )
      .renderData(
        type = "json",
        data = {
          error   : true,
          type    : "server_error",
          message : e.getMessage(),
          detail  : e.getDetail()
        }
      );
    }


}
