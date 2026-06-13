component singleton accessors="true" hint="Authentication of verified user from Idp User id"{
    
    // Register and login ( Idp basis)
    function syncFromJWT( required struct jwt ) {
        // Check if user already exists (login)
        var qUser = queryExecute("select * from users where idp_user_id = :sub",{ sub: arguments.jwt.sub },{ datasource: "jwks_auth"});

        if(qUser.recordCount) return qUser; 

		    // If first time login then create new user (register)-- 
        var insertResult = queryExecute("Insert into users (idp_user_id, email, is_active) VALUES (:sub, :email, 1)",
          {
            sub : arguments.jwt.sub,
            email: arguments.jwt.email ?: "",
          },
          { datasource : "jwks_auth", result : "res" }
        );

        // get new user ( just created)
        var newUser= queryExecute("select * from users Where idp_user_id = :sub",
          { sub: arguments.jwt.sub },
          { datasource : "jwks_auth"}
        );

        // auto-assign default role as user to new user (registered user)
        queryExecute("Insert into user_roles (user_id, role_id) 
          Select :uid, id_Pk from roles Where role_name = 'USER'",
          { uid : newUser.id_Pk[1] },
          { datasource : "jwks_auth" }
        );

        return newUser; 
    }

    // fetch permission for local user
    function getPermissionsForUser(required numeric userId){
      return queryExecute("Select DISTINCT p.permission_name from permissions p 
      INNER JOIN role_permissions rp on p.id_Pk = rp.permission_id 
      INNER JOIN user_roles ur on rp.role_id = ur.role_id 
      WHERE ur.user_id = :uid",
        { uid: arguments.userId },
        { datasource: "jwks_auth"}
      );
    }

    // fetch local user by PK ( after opaque token validation)
    function getUserById( required numeric userId ) {
      var userDetailsQry =  queryExecute("SELECT * FROM users WHERE id_Pk = :uid AND is_active = 1",
          { uid : arguments.userId },
          { datasource : "jwks_auth" }
      );
      return userDetailsQry ;  
    }

}