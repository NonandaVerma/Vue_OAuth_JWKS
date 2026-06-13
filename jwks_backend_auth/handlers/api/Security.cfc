component extends="coldbox.system.RestHandler"{

  this.allowedMethods = {
    jwks = "GET,OPTIONS"
  }

  // local jwks endpoint - merge publicKeys + noise keys dyanamically 
  function jwks(event, rc, prc){
    
    var basePath= controller.getAppRootPath() & "resources/apidocs/auth/secureAuth/";
    var realPath = basePath & "auth0Jwks.json"; // org public keys
    var noisePath = basePath & "noiseJwks.json";//noise keys

    // var jwksPath = expandPath("/resources/apidocs/auth/secureAuth/auth0Jwks.json"); // local jwks endpoint ( public keys)
    if(!fileExists(realPath) || !fileExists( noisePath)) {
      event.getResponse().setStatusCode(500);
      event.renderData(type = "json", data = {error = "JWKS source files missing"});
      return;
    }

    // read files 
    var realRaw  = fileRead(realPath);
    var noiseRaw = fileRead(noisePath);

    if(!isJSON(realRaw) || !isJSON(noiseRaw)) {
      event.getResponse().setStatusCode( 500 );
      event.renderData(type = "json", data = { error = "Invalid JSON in JWKS source files"});
      return;
    }

    var realJWKS  = deserializeJSON(realRaw);
    var noiseJWKS = deserializeJSON(noiseRaw);

    // validate structure
    if(!structKeyExists(realJWKS, "keys") || !isArray(realJWKS.keys) || !structKeyExists(noiseJWKS, "keys") || !isArray( noiseJWKS.keys)){
      event.getResponse().setStatusCode( 500 );
      event.renderData(type = "json", data = { error = "Invalid JWKS structure" });
      return;
    }

    // merge keys -- real and noise and shuffle for security 
    var combinedKeys = [];
    // combinedKeys.addAll(realJWKS.keys);
    // combinedKeys.addAll(noiseJWKS.keys);

    arrayAppend(combinedKeys, realJWKS.keys, true);
    arrayAppend(combinedKeys, noiseJWKS.keys, true);

    combinedKeys= shuffleArray(combinedKeys); // shuffle keys (on runtime)

    event.renderData(type = "json", data = { keys = combinedKeys});

    
    // var rawContent = fileRead(jwksPath); //Read file and parse it to ensure it's valid JSON
    // if(!isJSON( rawContent)) {
    //   event.getResponse().setStatusCode( 500 );
    //   event.renderData(type = "json", data = {error = "Local JWKS file contains invalid JSON"});
    //   return ;
    // }

    // var jwks = deserializeJSON(rawContent);

    // if(!structKeyExists( jwks, "keys" ) || !isArray( jwks.keys )) 
    // {
    //   event.getResponse().setStatusCode(500);
    //   event.renderData(type = "json", data = {error = "JWKS must contain a keys array"});
    //   return ;
    // }

    // event.renderData(type = "json", data = jwks);
  }

  // shuffle the arrays (real keys + noise keys)
  private array function shuffleArray(required array input) {
    var javaArray = createObject("java", "java.util.ArrayList").init();

    // CFML to Java
    for(var item in arguments.input){
      javaArray.add(item);
    }
    createObject("java", "java.util.Collections").shuffle(javaArray); // Shuffle

    // Java to CFML
    var shuffled = [];
    for(var i = 1; i <= javaArray.size(); i++){
      arrayAppend( shuffled, javaArray.get(i - 1));
    }
    return shuffled;
  }

}
