/**
 * @description Comprehensive Permission Set utility class demonstrating various permission set operations
 * @author      System
 * @createdDate 2025-10-28
 */
public with sharing class PermissionSetSample {
    
    // Constants for different permission sets
    private static final String PROPERTY_ADMIN_PS = 'Property_Admin_Access';
    private static final String PROPERTY_READ_PS = 'Property_Read_Only_Access';
    private static final String API_ACCESS_PS = 'API_Access_Permissions';
    
    /**
     * @description Creates multiple permission sets for different access levels
     * @return Map of permission set names to their records
     */
    public static Map<String, PermissionSet> createSamplePermissionSets() {
        Map<String, PermissionSet> permissionSets = new Map<String, PermissionSet>();
        
        try {
            // Check for existing permission sets
            List<PermissionSet> existingPS = [
                SELECT Id, Name, Label, Description 
                FROM PermissionSet 
                WHERE Name IN (:PROPERTY_ADMIN_PS, :PROPERTY_READ_PS, :API_ACCESS_PS)
                WITH USER_MODE
            ];
            
            Set<String> existingNames = new Set<String>();
            for (PermissionSet ps : existingPS) {
                existingNames.add(ps.Name);
                permissionSets.put(ps.Name, ps);
            }
            
            List<PermissionSet> newPermissionSets = new List<PermissionSet>();
            
            // Create Property Admin Permission Set
            if (!existingNames.contains(PROPERTY_ADMIN_PS)) {
                PermissionSet propertyAdmin = new PermissionSet(
                    Name = PROPERTY_ADMIN_PS,
                    Label = 'Property Admin Access',
                    Description = 'Full administrative access to Property objects and related functionality'
                );
                newPermissionSets.add(propertyAdmin);
            }
            
            // Create Property Read-Only Permission Set
            if (!existingNames.contains(PROPERTY_READ_PS)) {
                PermissionSet propertyReadOnly = new PermissionSet(
                    Name = PROPERTY_READ_PS,
                    Label = 'Property Read Only Access',
                    Description = 'Read-only access to Property objects for reporting and viewing'
                );
                newPermissionSets.add(propertyReadOnly);
            }
            
            // Create API Access Permission Set
            if (!existingNames.contains(API_ACCESS_PS)) {
                PermissionSet apiAccess = new PermissionSet(
                    Name = API_ACCESS_PS,
                    Label = 'API Access Permissions',
                    Description = 'API access permissions for external integrations and web services'
                );
                newPermissionSets.add(apiAccess);
            }
            
            // Insert new permission sets
            if (!newPermissionSets.isEmpty()) {
                insert newPermissionSets;
                System.debug(LoggingLevel.INFO, 
                    '✅ Created ' + newPermissionSets.size() + ' new permission sets');
                
                // Add newly created permission sets to the map
                for (PermissionSet ps : newPermissionSets) {
                    permissionSets.put(ps.Name, ps);
                }
            }
            
            return permissionSets;
            
        } catch (Exception ex) {
            System.debug(LoggingLevel.ERROR, 
                '❌ Error creating permission sets: ' + ex.getMessage());
            throw new AuraHandledException('Error creating permission sets: ' + ex.getMessage());
        }
    }
    
    /**
     * @description Assigns permission sets to users based on their roles
     * @param userIds List of user IDs to assign permission sets to
     * @param permissionSetType Type of permission set to assign (ADMIN, READ_ONLY, API)
     */
    public static void assignPermissionSetsByType(List<Id> userIds, String permissionSetType) {
        if (userIds == null || userIds.isEmpty()) {
            throw new AuraHandledException('User IDs list cannot be null or empty');
        }
        
        String permissionSetName;
        switch on permissionSetType.toUpperCase() {
            when 'ADMIN' {
                permissionSetName = PROPERTY_ADMIN_PS;
            }
            when 'READ_ONLY' {
                permissionSetName = PROPERTY_READ_PS;
            }
            when 'API' {
                permissionSetName = API_ACCESS_PS;
            }
            when else {
                throw new AuraHandledException('Invalid permission set type: ' + permissionSetType);
            }
        }
        
        try {
            // Get the permission set
            PermissionSet ps = [
                SELECT Id, Name 
                FROM PermissionSet 
                WHERE Name = :permissionSetName 
                WITH USER_MODE
                LIMIT 1
            ];
            
            // Check for existing assignments
            Set<Id> existingAssignments = new Set<Id>();
            for (PermissionSetAssignment psa : [
                SELECT AssigneeId 
                FROM PermissionSetAssignment 
                WHERE PermissionSetId = :ps.Id 
                AND AssigneeId IN :userIds
                WITH USER_MODE
            ]) {
                existingAssignments.add(psa.AssigneeId);
            }
            
            // Create new assignments
            List<PermissionSetAssignment> newAssignments = new List<PermissionSetAssignment>();
            for (Id userId : userIds) {
                if (!existingAssignments.contains(userId)) {
                    newAssignments.add(new PermissionSetAssignment(
                        AssigneeId = userId,
                        PermissionSetId = ps.Id
                    ));
                }
            }
            
            if (!newAssignments.isEmpty()) {
                insert newAssignments;
                System.debug(LoggingLevel.INFO, 
                    '✅ Assigned ' + permissionSetName + ' to ' + newAssignments.size() + ' users');
            }
            
        } catch (Exception ex) {
            System.debug(LoggingLevel.ERROR, 
                '❌ Error assigning permission sets: ' + ex.getMessage());
            throw new AuraHandledException('Error assigning permission sets: ' + ex.getMessage());
        }
    }
    
    /**
     * @description Removes permission set assignments from users
     * @param userIds List of user IDs to remove assignments from
     * @param permissionSetName Name of the permission set to remove
     */
    public static void removePermissionSetAssignments(List<Id> userIds, String permissionSetName) {
        if (userIds == null || userIds.isEmpty()) {
            throw new AuraHandledException('User IDs list cannot be null or empty');
        }
        
        try {
            // Get the permission set
            PermissionSet ps = [
                SELECT Id, Name 
                FROM PermissionSet 
                WHERE Name = :permissionSetName 
                WITH USER_MODE
                LIMIT 1
            ];
            
            // Find existing assignments
            List<PermissionSetAssignment> assignmentsToDelete = [
                SELECT Id 
                FROM PermissionSetAssignment 
                WHERE PermissionSetId = :ps.Id 
                AND AssigneeId IN :userIds
                WITH USER_MODE
            ];
            
            if (!assignmentsToDelete.isEmpty()) {
                delete assignmentsToDelete;
                System.debug(LoggingLevel.INFO, 
                    '✅ Removed ' + assignmentsToDelete.size() + ' permission set assignments');
            }
            
        } catch (Exception ex) {
            System.debug(LoggingLevel.ERROR, 
                '❌ Error removing permission set assignments: ' + ex.getMessage());
            throw new AuraHandledException('Error removing permission set assignments: ' + ex.getMessage());
        }
    }
    
    /**
     * @description Gets all permission sets assigned to a user
     * @param userId The user ID to check
     * @return List of permission sets assigned to the user
     */
    public static List<PermissionSet> getUserPermissionSets(Id userId) {
        if (userId == null) {
            throw new AuraHandledException('User ID cannot be null');
        }
        
        try {
            return [
                SELECT Id, Name, Label, Description
                FROM PermissionSet 
                WHERE Id IN (
                    SELECT PermissionSetId 
                    FROM PermissionSetAssignment 
                    WHERE AssigneeId = :userId
                )
                WITH USER_MODE
                ORDER BY Label
            ];
            
        } catch (Exception ex) {
            System.debug(LoggingLevel.ERROR, 
                '❌ Error retrieving user permission sets: ' + ex.getMessage());
            throw new AuraHandledException('Error retrieving user permission sets: ' + ex.getMessage());
        }
    }
    
    /**
     * @description Bulk assigns permission sets to multiple users
     * @param userPermissionMap Map of user IDs to list of permission set names
     */
    public static void bulkAssignPermissionSets(Map<Id, List<String>> userPermissionMap) {
        if (userPermissionMap == null || userPermissionMap.isEmpty()) {
            throw new AuraHandledException('User permission map cannot be null or empty');
        }
        
        try {
            // Get all permission sets
            Set<String> allPermissionSetNames = new Set<String>();
            for (List<String> psNames : userPermissionMap.values()) {
                allPermissionSetNames.addAll(psNames);
            }
            
            Map<String, Id> permissionSetMap = new Map<String, Id>();
            for (PermissionSet ps : [
                SELECT Id, Name 
                FROM PermissionSet 
                WHERE Name IN :allPermissionSetNames
                WITH USER_MODE
            ]) {
                permissionSetMap.put(ps.Name, ps.Id);
            }
            
            // Get existing assignments
            Set<String> existingAssignments = new Set<String>();
            for (PermissionSetAssignment psa : [
                SELECT AssigneeId, PermissionSetId 
                FROM PermissionSetAssignment 
                WHERE AssigneeId IN :userPermissionMap.keySet()
                AND PermissionSetId IN :permissionSetMap.values()
                WITH USER_MODE
            ]) {
                existingAssignments.add(psa.AssigneeId + '_' + psa.PermissionSetId);
            }
            
            // Create new assignments
            List<PermissionSetAssignment> newAssignments = new List<PermissionSetAssignment>();
            for (Id userId : userPermissionMap.keySet()) {
                for (String psName : userPermissionMap.get(userId)) {
                    Id permissionSetId = permissionSetMap.get(psName);
                    if (permissionSetId != null) {
                        String assignmentKey = userId + '_' + permissionSetId;
                        if (!existingAssignments.contains(assignmentKey)) {
                            newAssignments.add(new PermissionSetAssignment(
                                AssigneeId = userId,
                                PermissionSetId = permissionSetId
                            ));
                        }
                    }
                }
            }
            
            if (!newAssignments.isEmpty()) {
                insert newAssignments;
                System.debug(LoggingLevel.INFO, 
                    '✅ Bulk assigned ' + newAssignments.size() + ' permission sets');
            }
            
        } catch (Exception ex) {
            System.debug(LoggingLevel.ERROR, 
                '❌ Error in bulk permission set assignment: ' + ex.getMessage());
            throw new AuraHandledException('Error in bulk permission set assignment: ' + ex.getMessage());
        }
    }
    
    /**
     * @description Wrapper class for permission set information
     */
    public class PermissionSetInfo {
        @AuraEnabled public String id { get; set; }
        @AuraEnabled public String name { get; set; }
        @AuraEnabled public String label { get; set; }
        @AuraEnabled public String description { get; set; }
        @AuraEnabled public Boolean isAssigned { get; set; }
        
        public PermissionSetInfo(PermissionSet ps, Boolean assigned) {
            this.id = ps.Id;
            this.name = ps.Name;
            this.label = ps.Label;
            this.description = ps.Description;
            this.isAssigned = assigned;
        }
    }
    
    /**
     * @description Gets permission set information for Lightning components
     * @param userId The user ID to check assignments for
     * @return List of permission set information
     */
    @AuraEnabled(cacheable=true)
    public static List<PermissionSetInfo> getPermissionSetInfo(Id userId) {
        try {
            // Get all custom permission sets
            List<PermissionSet> allPermissionSets = [
                SELECT Id, Name, Label, Description
                FROM PermissionSet 
                WHERE IsCustom = true
                WITH USER_MODE
                ORDER BY Label
            ];
            
            // Get assigned permission sets for the user
            Set<Id> assignedPermissionSetIds = new Set<Id>();
            if (userId != null) {
                for (PermissionSetAssignment psa : [
                    SELECT PermissionSetId 
                    FROM PermissionSetAssignment 
                    WHERE AssigneeId = :userId
                    WITH USER_MODE
                ]) {
                    assignedPermissionSetIds.add(psa.PermissionSetId);
                }
            }
            
            // Create permission set info list
            List<PermissionSetInfo> permissionSetInfoList = new List<PermissionSetInfo>();
            for (PermissionSet ps : allPermissionSets) {
                Boolean isAssigned = assignedPermissionSetIds.contains(ps.Id);
                permissionSetInfoList.add(new PermissionSetInfo(ps, isAssigned));
            }
            
            return permissionSetInfoList;
            
        } catch (Exception ex) {
            System.debug(LoggingLevel.ERROR, 
                '❌ Error getting permission set info: ' + ex.getMessage());
            throw new AuraHandledException('Error getting permission set info: ' + ex.getMessage());
        }
    }
}