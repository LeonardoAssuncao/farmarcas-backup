global class SimplifiedRegHandler implements Auth.RegistrationHandler {

    global boolean canCreateUser(Auth.UserData data) {
        return true;
    }

    global User createUser(Id portalId, Auth.UserData data) {
        
        system.debug(data);
        
        String radarUserId = data.attributeMap.get('sub');
        
        if (String.isBlank(radarUserId)) {
            throw new AuraHandledException('ID do usuário do Radar não encontrado.');
        }

        List<User> existingUser = [SELECT Id, Email FROM User WHERE FederationIdentifier = :radarUserId LIMIT 1];

        if (!existingUser.isEmpty()) {
            return existingUser[0];
        }

        List<Profile> profiles = [
            SELECT 
            	Id 
            FROM 
            	Profile 
            WHERE 
            	Name IN ('Standard User')
        ];
        
        User newUser = new User(
        	Username = data.username + '@myorg.com',
        	Email = data.email,
        	FirstName = data.firstName,
        	LastName = data.lastName,
        	Alias = data.username.substring(0, 5),
        	LanguageLocaleKey = UserInfo.getLocale(),
        	LocaleSidKey = UserInfo.getLocale(),
        	EmailEncodingKey = 'UTF-8',
        	TimeZoneSidKey = 'America/Los_Angeles',
        	ProfileId = profiles[0].Id,
        	FederationIdentifier = radarUserId
        );
        
        insert newUser;
        
        return newUser;
    }

    global void updateUser(Id userId, Id portalId, Auth.UserData data) {
        
        User u = [SELECT Id, Email FROM User WHERE Id = :userId];
        
        u.Email = data.email;
        
        update(u);
       
    }
}