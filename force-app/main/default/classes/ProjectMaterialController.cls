public with sharing class ProjectMaterialController {
    
    /**
     * Invocable method for Flow to save Project Material records
     * Handles both insert and update operations
     */
    @InvocableMethod(label='Save Project Materials' 
                     description='Saves Project Material records from the Flow'
                     category='Project Material')
    public static List<SaveResult> saveProjectMaterials(List<SaveRequest> requests) {
        List<SaveResult> results = new List<SaveResult>();
        
        for (SaveRequest request : requests) {
            SaveResult result = new SaveResult();
            result.success = true;
            
            try {
                // Separate records for insert and update
                List<Project_Material__c> recordsToInsert = new List<Project_Material__c>();
                List<Project_Material__c> recordsToUpdate = new List<Project_Material__c>();
                
                for (Project_Material__c material : request.projectMaterials) {
                    // Calculate totals before saving
                    if (material.Quantity_QTY__c != null) {
                        Decimal qty = material.Quantity_QTY__c;
                        Decimal nonUSCost = material.Non_U_S_Material_Cost_Unit_of_Measure__c != null ? 
                                           material.Non_U_S_Material_Cost_Unit_of_Measure__c : 0;
                        Decimal usCost = material.U_S_Material_Cost_per_Unit_of_Measure__c != null ? 
                                        material.U_S_Material_Cost_per_Unit_of_Measure__c : 0;
                        
                        material.Total_Non_U_S_Material_Cost__c = qty * nonUSCost;
                        material.Total_U_S_Material_Cost__c = qty * usCost;
                        material.Total_Material_Cost__c = material.Total_Non_U_S_Material_Cost__c + 
                                                          material.Total_U_S_Material_Cost__c;
                    }
                    
                    if (material.Id == null) {
                        recordsToInsert.add(material);
                    } else {
                        recordsToUpdate.add(material);
                    }
                }
                
                // Perform DML operations
                if (!recordsToInsert.isEmpty()) {
                    insert recordsToInsert;
                    result.insertedRecords = recordsToInsert;
                }
                
                if (!recordsToUpdate.isEmpty()) {
                    update recordsToUpdate;
                    result.updatedRecords = recordsToUpdate;
                }
                
                // Delete records if any
                if (request.recordIdsToDelete != null && !request.recordIdsToDelete.isEmpty()) {
                    List<Project_Material__c> recordsToDelete = [
                        SELECT Id 
                        FROM Project_Material__c 
                        WHERE Id IN :request.recordIdsToDelete
                    ];
                    
                    if (!recordsToDelete.isEmpty()) {
                        delete recordsToDelete;
                        result.deletedCount = recordsToDelete.size();
                    }
                }
                
                // Calculate summary totals
                result.totalUSCost = 0;
                result.totalNonUSCost = 0;
                result.totalMaterialCost = 0;
                
                List<Project_Material__c> allRecords = new List<Project_Material__c>();
                allRecords.addAll(recordsToInsert);
                allRecords.addAll(recordsToUpdate);
                
                for (Project_Material__c material : allRecords) {
                    result.totalUSCost += material.Total_U_S_Material_Cost__c != null ? 
                                          material.Total_U_S_Material_Cost__c : 0;
                    result.totalNonUSCost += material.Total_Non_U_S_Material_Cost__c != null ? 
                                             material.Total_Non_U_S_Material_Cost__c : 0;
                    result.totalMaterialCost += material.Total_Material_Cost__c != null ? 
                                               material.Total_Material_Cost__c : 0;
                }
                
                // Calculate percentages
                if (result.totalMaterialCost > 0) {
                    result.usPercentage = (result.totalUSCost / result.totalMaterialCost) * 100;
                    result.nonUSPercentage = (result.totalNonUSCost / result.totalMaterialCost) * 100;
                } else {
                    result.usPercentage = 0;
                    result.nonUSPercentage = 0;
                }
                
            } catch (Exception e) {
                result.success = false;
                result.errorMessage = e.getMessage();
            }
            
            results.add(result);
        }
        
        return results;
    }
    
    /**
     * Input class for the invocable method
     */
    public class SaveRequest {
        @InvocableVariable(label='Project Materials' required=true)
        public List<Project_Material__c> projectMaterials;
        
        @InvocableVariable(label='Record IDs to Delete')
        public List<String> recordIdsToDelete;
    }
    
    /**
     * Output class for the invocable method
     */
    public class SaveResult {
        @InvocableVariable(label='Success')
        public Boolean success;
        
        @InvocableVariable(label='Error Message')
        public String errorMessage;
        
        @InvocableVariable(label='Inserted Records')
        public List<Project_Material__c> insertedRecords;
        
        @InvocableVariable(label='Updated Records')
        public List<Project_Material__c> updatedRecords;
        
        @InvocableVariable(label='Deleted Count')
        public Integer deletedCount;
        
        @InvocableVariable(label='Total US Cost')
        public Decimal totalUSCost;
        
        @InvocableVariable(label='Total Non-US Cost')
        public Decimal totalNonUSCost;
        
        @InvocableVariable(label='Total Material Cost')
        public Decimal totalMaterialCost;
        
        @InvocableVariable(label='US Percentage')
        public Decimal usPercentage;
        
        @InvocableVariable(label='Non-US Percentage')
        public Decimal nonUSPercentage;
    }
    
    /**
     * Method to fetch existing Project Materials for a Waiver
     * Can be called from Flow using Get Records or Apex Action
     */
    @AuraEnabled(cacheable=true)
    public static List<Project_Material__c> getProjectMaterials(Id waiverId) {
        return [
            SELECT Id, 
                   Name,  // Auto Number field
                   Level__c,
                   Project_Components_Subcomponents__c,
                   Quantity_QTY__c,
                   Unit_of_Measure__c,
                   Non_U_S_Material_Cost_Unit_of_Measure__c,
                   Total_Non_U_S_Material_Cost__c,
                   Country_of_Non_U_S_Materials__c,
                   U_S_Material_Cost_per_Unit_of_Measure__c,
                   Total_U_S_Material_Cost__c,
                   Total_Material_Cost__c,
                   Waiver__c
            FROM Project_Material__c
            WHERE Waiver__c = :waiverId
            ORDER BY Level__c NULLS LAST, CreatedDate
        ];
    }
    
    /**
     * Method to update Waiver totals after materials are saved
     * Called directly from the main save method, or can be called separately
     */
    public static List<WaiverUpdateResult> updateWaiverTotals(List<Id> waiverIds) {
        List<WaiverUpdateResult> results = new List<WaiverUpdateResult>();
        
        for (Id waiverId : waiverIds) {
            WaiverUpdateResult result = new WaiverUpdateResult();
            result.waiverId = waiverId;
            
            try {
                // Get all materials for this waiver
                List<Project_Material__c> materials = [
                    SELECT Total_U_S_Material_Cost__c,
                           Total_Non_U_S_Material_Cost__c,
                           Total_Material_Cost__c
                    FROM Project_Material__c
                    WHERE Waiver__c = :waiverId
                ];
                
                // Calculate totals
                Decimal totalUS = 0;
                Decimal totalNonUS = 0;
                Decimal totalMaterial = 0;
                
                for (Project_Material__c material : materials) {
                    totalUS += material.Total_U_S_Material_Cost__c != null ? 
                              material.Total_U_S_Material_Cost__c : 0;
                    totalNonUS += material.Total_Non_U_S_Material_Cost__c != null ? 
                                 material.Total_Non_U_S_Material_Cost__c : 0;
                    totalMaterial += material.Total_Material_Cost__c != null ? 
                                    material.Total_Material_Cost__c : 0;
                }
                
                // Update waiver record with calculated totals
                // Convert to String format to match field types
                Waiver__c waiver = new Waiver__c(
                    Id = waiverId,
                    Total_Material_Cost__c = String.valueOf(totalMaterial),
                    Total_US_Material_Content_Cost__c = String.valueOf(totalUS),
                    Total_Non_US_Material_Content_Cost__c = String.valueOf(totalNonUS),
                    US_Content_Percentage__c = String.valueOf(totalMaterial > 0 ? (totalUS / totalMaterial) * 100 : 0),
                    Non_US_Content_Percentage__c = String.valueOf(totalMaterial > 0 ? (totalNonUS / totalMaterial) * 100 : 0)
                );

                update waiver;
                
                result.success = true;
                result.totalUSCost = totalUS;
                result.totalNonUSCost = totalNonUS;
                result.totalMaterialCost = totalMaterial;
                
            } catch (Exception e) {
                result.success = false;
                result.errorMessage = e.getMessage();
            }
            
            results.add(result);
        }
        
        return results;
    }
    
    public class WaiverUpdateResult {
        @InvocableVariable(label='Waiver ID')
        public Id waiverId;
        
        @InvocableVariable(label='Success')
        public Boolean success;
        
        @InvocableVariable(label='Error Message')
        public String errorMessage;
        
        @InvocableVariable(label='Total US Cost')
        public Decimal totalUSCost;
        
        @InvocableVariable(label='Total Non-US Cost')
        public Decimal totalNonUSCost;
        
        @InvocableVariable(label='Total Material Cost')
        public Decimal totalMaterialCost;
    }
}