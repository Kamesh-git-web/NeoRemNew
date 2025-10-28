/**
 * @description Utility class for common permission set operations
 * @author      System
 * @createdDate 2025-10-28
 */
public with sharing class PermissionSetUtils {
    
    /**
     * @description Gets permission set by name
     * @param permissionSetName The API name of the permission set
     * @return PermissionSet record or null if not found
     */
    public static PermissionSet getPermissionSetByName(String permissionSetName) {
        try {
            return [
                SELECT Id, Name, Label, Description
                FROM PermissionSet 
                WHERE Name = :permissionSetName 
                WITH USER_MODE
                LIMIT 1
            ];
        } catch (QueryException e) {
            System.debug(LoggingLevel.WARN, 
                'Permission set not found: ' + permissionSetName);
            return null;
        }
    }
    
    /**
     * @description Checks if a user has a specific permission set assigned
     * @param userId The user ID to check
     * @param permissionSetName The permission set name to check
     * @return True if the user has the permission set assigned
     */
    public static Boolean userHasPermissionSet(Id userId, String permissionSetName) {
        if (userId == null || String.isBlank(permissionSetName)) {
            return false;
        }
        
        try {
            Integer count = [
                SELECT COUNT()
                FROM PermissionSetAssignment 
                WHERE AssigneeId = :userId 
                AND PermissionSet.Name = :permissionSetName
                WITH USER_MODE
            ];
            return count > 0;
        } catch (QueryException e) {
            System.debug(LoggingLevel.ERROR, 
                'Error checking permission set assignment: ' + e.getMessage());
            return false;
        }
    }
    
    /**
     * @description Gets all users assigned to a specific permission set
     * @param permissionSetName The permission set name
     * @return List of User records
     */
    public static List<User> getUsersWithPermissionSet(String permissionSetName) {
        if (String.isBlank(permissionSetName)) {
            return new List<User>();
        }
        
        try {
            return [
                SELECT Id, Name, Email, Username, IsActive
                FROM User 
                WHERE Id IN (
                    SELECT AssigneeId 
                    FROM PermissionSetAssignment 
                    WHERE PermissionSet.Name = :permissionSetName
                )
                WITH USER_MODE
                ORDER BY Name
            ];
        } catch (QueryException e) {
            System.debug(LoggingLevel.ERROR, 
                'Error retrieving users with permission set: ' + e.getMessage());
            return new List<User>();
        }
    }
    
    /**
     * @description Creates a simple permission set with basic configuration
     * @param name API name for the permission set
     * @param label Display label for the permission set
     * @param description Description of the permission set
     * @return Created PermissionSet record
     */
    public static PermissionSet createSimplePermissionSet(String name, String label, String description) {
        if (String.isBlank(name) || String.isBlank(label)) {
            throw new IllegalArgumentException('Name and label are required');
        }
        
        // Check if permission set already exists
        PermissionSet existing = getPermissionSetByName(name);
        if (existing != null) {
            System.debug(LoggingLevel.INFO, 
                'Permission set already exists: ' + name);
            return existing;
        }
        
        try {
            PermissionSet newPS = new PermissionSet(
                Name = name,
                Label = label,
                Description = description
            );
            
            insert newPS;
            System.debug(LoggingLevel.INFO, 
                '✅ Created permission set: ' + name);
            
            return newPS;
            
        } catch (DmlException e) {
            System.debug(LoggingLevel.ERROR, 
                '❌ Error creating permission set: ' + e.getMessage());
            throw new AuraHandledException('Error creating permission set: ' + e.getMessage());
        }
    }
    
    /**
     * @description Assigns a permission set to a user (safe method with checks)
     * @param userId The user ID
     * @param permissionSetName The permission set name
     * @return True if assignment was successful or already exists
     */
    public static Boolean safeAssignPermissionSet(Id userId, String permissionSetName) {
        if (userId == null || String.isBlank(permissionSetName)) {
            return false;
        }
        
        // Check if already assigned
        if (userHasPermissionSet(userId, permissionSetName)) {
            System.debug(LoggingLevel.INFO, 
                'Permission set already assigned to user: ' + userId);
            return true;
        }
        
        try {
            PermissionSet ps = getPermissionSetByName(permissionSetName);
            if (ps == null) {
                System.debug(LoggingLevel.ERROR, 
                    'Permission set not found: ' + permissionSetName);
                return false;
            }
            
            PermissionSetAssignment assignment = new PermissionSetAssignment(
                AssigneeId = userId,
                PermissionSetId = ps.Id
            );
            
            insert assignment;
            System.debug(LoggingLevel.INFO, 
                '✅ Assigned permission set ' + permissionSetName + ' to user: ' + userId);
            
            return true;
            
        } catch (DmlException e) {
            System.debug(LoggingLevel.ERROR, 
                '❌ Error assigning permission set: ' + e.getMessage());
            return false;
        }
    }
    
    /**
     * @description Removes a permission set assignment from a user
     * @param userId The user ID
     * @param permissionSetName The permission set name
     * @return True if removal was successful or assignment didn't exist
     */
    public static Boolean safeRemovePermissionSet(Id userId, String permissionSetName) {
        if (userId == null || String.isBlank(permissionSetName)) {
            return false;
        }
        
        try {
            List<PermissionSetAssignment> assignments = [
                SELECT Id 
                FROM PermissionSetAssignment 
                WHERE AssigneeId = :userId 
                AND PermissionSet.Name = :permissionSetName
                WITH USER_MODE
            ];
            
            if (assignments.isEmpty()) {
                System.debug(LoggingLevel.INFO, 
                    'No permission set assignment found to remove');
                return true;
            }
            
            delete assignments;
            System.debug(LoggingLevel.INFO, 
                '✅ Removed permission set ' + permissionSetName + ' from user: ' + userId);
            
            return true;
            
        } catch (DmlException e) {
            System.debug(LoggingLevel.ERROR, 
                '❌ Error removing permission set: ' + e.getMessage());
            return false;
        }
    }
}