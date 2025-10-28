/**
 * @description Test class for PermissionSetSample
 * @author      System
 * @createdDate 2025-10-28
 */
@IsTest
private class PermissionSetSampleTest {
    
    @TestSetup
    static void setupTestData() {
        // Create test users
        List<User> testUsers = new List<User>();
        Profile standardProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        
        for (Integer i = 1; i <= 3; i++) {
            User testUser = new User(
                FirstName = 'Test',
                LastName = 'User' + i,
                Email = 'testuser' + i + '@example.com',
                Username = 'testuser' + i + '@example.com.test',
                Alias = 'tuser' + i,
                TimeZoneSidKey = 'America/New_York',
                LocaleSidKey = 'en_US',
                EmailEncodingKey = 'UTF-8',
                LanguageLocaleKey = 'en_US',
                ProfileId = standardProfile.Id
            );
            testUsers.add(testUser);
        }
        insert testUsers;
    }
    
    @IsTest
    static void testCreateSamplePermissionSets() {
        Test.startTest();
        
        Map<String, PermissionSet> result = PermissionSetSample.createSamplePermissionSets();
        
        Test.stopTest();
        
        // Verify permission sets were created
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(3, result.size(), 'Should create 3 permission sets');
        
        // Verify specific permission sets exist
        System.assert(result.containsKey('Property_Admin_Access'), 'Should contain Property Admin Access');
        System.assert(result.containsKey('Property_Read_Only_Access'), 'Should contain Property Read Only Access');
        System.assert(result.containsKey('API_Access_Permissions'), 'Should contain API Access Permissions');
        
        // Verify permission sets in database
        List<PermissionSet> createdPS = [
            SELECT Id, Name, Label, Description 
            FROM PermissionSet 
            WHERE Name IN ('Property_Admin_Access', 'Property_Read_Only_Access', 'API_Access_Permissions')
        ];
        System.assertEquals(3, createdPS.size(), 'Should have 3 permission sets in database');
    }
    
    @IsTest
    static void testCreateSamplePermissionSetsIdempotent() {
        // First creation
        PermissionSetSample.createSamplePermissionSets();
        
        Test.startTest();
        
        // Second creation should not create duplicates
        Map<String, PermissionSet> result = PermissionSetSample.createSamplePermissionSets();
        
        Test.stopTest();
        
        // Verify no duplicates were created
        List<PermissionSet> allPS = [
            SELECT Id, Name 
            FROM PermissionSet 
            WHERE Name IN ('Property_Admin_Access', 'Property_Read_Only_Access', 'API_Access_Permissions')
        ];
        System.assertEquals(3, allPS.size(), 'Should still have only 3 permission sets');
    }
    
    @IsTest
    static void testAssignPermissionSetsByType() {
        // Setup
        PermissionSetSample.createSamplePermissionSets();
        List<User> testUsers = [SELECT Id FROM User WHERE FirstName = 'Test' LIMIT 2];
        List<Id> userIds = new List<Id>();
        for (User u : testUsers) {
            userIds.add(u.Id);
        }
        
        Test.startTest();
        
        PermissionSetSample.assignPermissionSetsByType(userIds, 'ADMIN');
        
        Test.stopTest();
        
        // Verify assignments
        List<PermissionSetAssignment> assignments = [
            SELECT Id, AssigneeId, PermissionSet.Name 
            FROM PermissionSetAssignment 
            WHERE AssigneeId IN :userIds 
            AND PermissionSet.Name = 'Property_Admin_Access'
        ];
        System.assertEquals(2, assignments.size(), 'Should have 2 assignments');
    }
    
    @IsTest
    static void testAssignPermissionSetsByTypeInvalidType() {
        List<User> testUsers = [SELECT Id FROM User WHERE FirstName = 'Test' LIMIT 1];
        List<Id> userIds = new List<Id>();
        for (User u : testUsers) {
            userIds.add(u.Id);
        }
        
        Test.startTest();
        
        try {
            PermissionSetSample.assignPermissionSetsByType(userIds, 'INVALID');
            System.assert(false, 'Should have thrown an exception');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage().contains('Invalid permission set type'), 
                'Should throw invalid type exception');
        }
        
        Test.stopTest();
    }
    
    @IsTest
    static void testRemovePermissionSetAssignments() {
        // Setup
        PermissionSetSample.createSamplePermissionSets();
        List<User> testUsers = [SELECT Id FROM User WHERE FirstName = 'Test' LIMIT 2];
        List<Id> userIds = new List<Id>();
        for (User u : testUsers) {
            userIds.add(u.Id);
        }
        
        // Assign first
        PermissionSetSample.assignPermissionSetsByType(userIds, 'READ_ONLY');
        
        Test.startTest();
        
        PermissionSetSample.removePermissionSetAssignments(userIds, 'Property_Read_Only_Access');
        
        Test.stopTest();
        
        // Verify assignments were removed
        List<PermissionSetAssignment> assignments = [
            SELECT Id 
            FROM PermissionSetAssignment 
            WHERE AssigneeId IN :userIds 
            AND PermissionSet.Name = 'Property_Read_Only_Access'
        ];
        System.assertEquals(0, assignments.size(), 'Should have no assignments');
    }
    
    @IsTest
    static void testGetUserPermissionSets() {
        // Setup
        PermissionSetSample.createSamplePermissionSets();
        User testUser = [SELECT Id FROM User WHERE FirstName = 'Test' LIMIT 1];
        PermissionSetSample.assignPermissionSetsByType(new List<Id>{testUser.Id}, 'API');
        
        Test.startTest();
        
        List<PermissionSet> result = PermissionSetSample.getUserPermissionSets(testUser.Id);
        
        Test.stopTest();
        
        // Verify result
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(1, result.size(), 'Should have 1 permission set');
        System.assertEquals('API_Access_Permissions', result[0].Name, 'Should be API access permission set');
    }
    
    @IsTest
    static void testBulkAssignPermissionSets() {
        // Setup
        PermissionSetSample.createSamplePermissionSets();
        List<User> testUsers = [SELECT Id FROM User WHERE FirstName = 'Test'];
        
        Map<Id, List<String>> userPermissionMap = new Map<Id, List<String>>();
        userPermissionMap.put(testUsers[0].Id, new List<String>{'Property_Admin_Access', 'API_Access_Permissions'});
        userPermissionMap.put(testUsers[1].Id, new List<String>{'Property_Read_Only_Access'});
        
        Test.startTest();
        
        PermissionSetSample.bulkAssignPermissionSets(userPermissionMap);
        
        Test.stopTest();
        
        // Verify assignments
        List<PermissionSetAssignment> assignments = [
            SELECT Id, AssigneeId, PermissionSet.Name 
            FROM PermissionSetAssignment 
            WHERE AssigneeId IN :testUsers
        ];
        System.assertEquals(3, assignments.size(), 'Should have 3 total assignments');
    }
    
    @IsTest
    static void testGetPermissionSetInfo() {
        // Setup
        PermissionSetSample.createSamplePermissionSets();
        User testUser = [SELECT Id FROM User WHERE FirstName = 'Test' LIMIT 1];
        PermissionSetSample.assignPermissionSetsByType(new List<Id>{testUser.Id}, 'ADMIN');
        
        Test.startTest();
        
        List<PermissionSetSample.PermissionSetInfo> result = 
            PermissionSetSample.getPermissionSetInfo(testUser.Id);
        
        Test.stopTest();
        
        // Verify result
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(result.size() >= 3, 'Should have at least 3 permission sets');
        
        // Check that at least one is marked as assigned
        Boolean foundAssigned = false;
        for (PermissionSetSample.PermissionSetInfo info : result) {
            if (info.isAssigned) {
                foundAssigned = true;
                break;
            }
        }
        System.assert(foundAssigned, 'Should have at least one assigned permission set');
    }
    
    @IsTest
    static void testNullParameterHandling() {
        Test.startTest();
        
        // Test null user IDs
        try {
            PermissionSetSample.assignPermissionSetsByType(null, 'ADMIN');
            System.assert(false, 'Should have thrown an exception');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage().contains('cannot be null'), 'Should handle null user IDs');
        }
        
        // Test null user ID for getUserPermissionSets
        try {
            PermissionSetSample.getUserPermissionSets(null);
            System.assert(false, 'Should have thrown an exception');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage().contains('cannot be null'), 'Should handle null user ID');
        }
        
        Test.stopTest();
    }
}