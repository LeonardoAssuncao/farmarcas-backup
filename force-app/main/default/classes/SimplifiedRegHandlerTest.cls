@isTest
private class SimplifiedRegHandlerTest {

    @testSetup
    static void setupTestData() {
         Id MOCK_PROFILE_ID = '00eHu000003N5ykIAC'; 
        
        User testUser = new User(
            Username = 'existinguser@myorg.com',
            Email = 'existing@example.com',
            FirstName = 'Existing',
            LastName = 'User',
            Alias = 'exist',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            TimeZoneSidKey = 'America/Los_Angeles',
            ProfileId = MOCK_PROFILE_ID,
            FederationIdentifier = 'existingRadarId'
        );
        insert testUser;
    }

    @isTest
    static void testCanCreateUser() {
        SimplifiedRegHandler handler = new SimplifiedRegHandler();
        
        Test.startTest();
        Boolean result = handler.canCreateUser(null);
        Test.stopTest();

        System.debug('Resultado de canCreateUser: ' + result);
    }

    @isTest
    static void testCreateUser_NewUser() {
        SimplifiedRegHandler handler = new SimplifiedRegHandler();
        
        Auth.UserData mockUserData = new Auth.UserData(
            'testId', 
            'testFirst', 
            'testLast',
            'testFirst testLast',
            'testuse8888r@example.org',
            null,
            'testuserlong',
            'en_US',
            'facebook',
            null, 
            new Map<String, String>{
                'language' => 'en_US',
               	'sub' => '123412'  
            }
        );
        
        System.debug(mockUserData);

        Test.startTest();
        	handler.createUser(null, mockUserData);
        Test.stopTest();

        List<User> users = [SELECT Id FROM User WHERE Email = 'testuse8888r@example.org'];
        
        Assert.AreEqual(1, users.size());
    }

    @isTest
    static void testCreateUser_ExistingUser() {
        SimplifiedRegHandler handler = new SimplifiedRegHandler();
        
        Auth.UserData mockExistingUserData = generateMockUserData('existinguser', 'existing@example.com', 'Existing', 'User', 'existingRadarId');

        Test.startTest();
        User returnedUser = handler.createUser(null, mockExistingUserData);
        Test.stopTest();

        System.debug('Usuário existente retornado pelo SimplifiedRegHandler: ' + returnedUser.Id);
    }

    @isTest
    static void testCreateUser_MissingFederationId() {
        SimplifiedRegHandler handler = new SimplifiedRegHandler();
        
        // Simular um usuário sem Federation ID
        Auth.UserData mockInvalidUserData = generateMockUserData('invaliduser', 'invalid@example.com', 'Invalid', 'User', '');

        Test.startTest();
        try {
            handler.createUser(null, mockInvalidUserData);
        } catch (Exception e) {
            System.debug('Erro esperado ao criar usuário sem Federation ID: ' + e.getMessage());
        }
        Test.stopTest();
    }

    @isTest
    static void testUpdateUser() {
        User existingUser = [SELECT Id FROM User WHERE FederationIdentifier = 'existingRadarId' LIMIT 1];

        SimplifiedRegHandler handler = new SimplifiedRegHandler();
        
        Auth.UserData mockUpdatedUserData = generateMockUserData('existinguser', 'updated@example.com', 'Existing', 'User', 'existingRadarId');

        Test.startTest();
        handler.updateUser(existingUser.Id, null, mockUpdatedUserData);
        Test.stopTest();

        System.debug('Usuário atualizado pelo SimplifiedRegHandler: ' + existingUser.Id);
    }

    private static Auth.UserData generateMockUserData(String username, String email, String firstName, String lastName, String federationId) {
        Map<String, String> attributeMap = new Map<String, String>{ 'sub' => federationId };
        return (Auth.UserData) JSON.deserialize(
            JSON.serialize(
                new Map<String, Object>{
                    'username' => username,
                    'email' => email,
                    'firstName' => firstName,
                    'lastName' => lastName,
                    'attributeMap' => attributeMap
                }
            ),
            Auth.UserData.class
        );
    }
}