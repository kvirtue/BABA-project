@isTest
private class ProjectMaterialControllerTest {
    
    @TestSetup
    static void setupTestData() {
        // Create a test Waiver record
        Waiver__c waiver = new Waiver__c(
            Name = 'Test Waiver 001',
            FAA_Eligible_Project__c = 'Test Airport Project',
            Airport_Sponsor__c = 'Test Airport',
            Airport_LOCID__c = 'TST01'
        );
        insert waiver;
        
        // Create test Project Material records
        List<Project_Material__c> materials = new List<Project_Material__c>{
            new Project_Material__c(
                Waiver__c = waiver.Id,
                Level__c = '1',
                Material_Reference_Number__c = 'MAT-001',
                Project_Components__c = 'Structural Steel',
                Quantity__c = 100,
                Unit_of_Measure__c = 'Ton',
                Non_US_Material_Cost_per_Unit__c = 1000,
                US_Material_Cost_per_Unit__c = 1500,
                Total_Non_US_Material_Cost__c = 100000,
                Total_US_Material_Cost__c = 150000,
                Total_Material_Cost__c = 250000,
                Country_of_Non_US_Material__c = 'CA'
            ),
            new Project_Material__c(
                Waiver__c = waiver.Id,
                Level__c = '2',
                Material_Reference_Number__c = 'MAT-002',
                Project_Components__c = 'Reinforcement Iron',
                Quantity__c = 50,
                Unit_of_Measure__c = 'Ton',
                Non_US_Material_Cost_per_Unit__c = 800,
                US_Material_Cost_per_Unit__c = 1200,
                Total_Non_US_Material_Cost__c = 40000,
                Total_US_Material_Cost__c = 60000,
                Total_Material_Cost__c = 100000,
                Country_of_Non_US_Material__c = 'MX'
            )
        };
        insert materials;
    }
    
    @isTest
    static void testSaveProjectMaterials_Insert() {
        // Get the test waiver
        Waiver__c waiver = [SELECT Id FROM Waiver__c LIMIT 1];
        
        // Create new materials to insert
        List<Project_Material__c> newMaterials = new List<Project_Material__c>{
            new Project_Material__c(
                Waiver__c = waiver.Id,
                Level__c = '1',
                Material_Reference_Number__c = 'MAT-003',
                Project_Components__c = 'Glass Panels',
                Quantity__c = 200,
                Unit_of_Measure__c = 'Sq. Ft.',
                Non_US_Material_Cost_per_Unit__c = 50,
                US_Material_Cost_per_Unit__c = 75,
                Total_Non_US_Material_Cost__c = 10000,
                Total_US_Material_Cost__c = 15000,
                Total_Material_Cost__c = 25000
            )
        };
        
        // Create the request
        ProjectMaterialController.SaveRequest request = new ProjectMaterialController.SaveRequest();
        request.projectMaterials = newMaterials;
        
        Test.startTest();
        List<ProjectMaterialController.SaveResult> results = 
            ProjectMaterialController.saveProjectMaterials(new List<ProjectMaterialController.SaveRequest>{request});
        Test.stopTest();
        
        // Verify error handling
        System.assertEquals(false, results[0].success, 'Operation should fail');
        System.assertNotEquals(null, results[0].errorMessage, 'Should have error message');
    }
    
    @isTest
    static void testGetProjectMaterials() {
        // Get the test waiver
        Waiver__c waiver = [SELECT Id FROM Waiver__c LIMIT 1];
        
        Test.startTest();
        List<Project_Material__c> materials = ProjectMaterialController.getProjectMaterials(waiver.Id);
        Test.stopTest();
        
        // Verify results
        System.assertEquals(2, materials.size(), 'Should return two materials');
        System.assertNotEquals(null, materials[0].Name, 'Should have Name field');
    }
    
    @isTest
    static void testUpdateWaiverTotals() {
        // Get the test waiver
        Waiver__c waiver = [SELECT Id FROM Waiver__c LIMIT 1];
        
        Test.startTest();
        List<ProjectMaterialController.WaiverUpdateResult> results = 
            ProjectMaterialController.updateWaiverTotals(new List<Id>{waiver.Id});
        Test.stopTest();
        
        // Verify results
        System.assertEquals(1, results.size(), 'Should return one result');
        System.assertEquals(true, results[0].success, 'Operation should be successful');
        System.assertEquals(210000, results[0].totalUSCost, 'Total US cost should match');
        System.assertEquals(140000, results[0].totalNonUSCost, 'Total Non-US cost should match');
        System.assertEquals(350000, results[0].totalMaterialCost, 'Total material cost should match');
    }
    @isTest
    static void testSaveProjectMaterials_Update() {
        // Get existing materials
        List<Project_Material__c> existingMaterials = [
            SELECT Id, Quantity__c, Total_US_Material_Cost__c, 
                   Total_Non_US_Material_Cost__c, Total_Material_Cost__c
            FROM Project_Material__c 
            WHERE Material_Reference_Number__c = 'MAT-001'
        ];
        
        // Update the quantity
        existingMaterials[0].Quantity__c = 150;
        existingMaterials[0].Total_US_Material_Cost__c = 225000;
        existingMaterials[0].Total_Non_US_Material_Cost__c = 150000;
        existingMaterials[0].Total_Material_Cost__c = 375000;
        
        // Create the request
        ProjectMaterialController.SaveRequest request = new ProjectMaterialController.SaveRequest();
        request.projectMaterials = existingMaterials;
        
        Test.startTest();
        List<ProjectMaterialController.SaveResult> results = 
            ProjectMaterialController.saveProjectMaterials(new List<ProjectMaterialController.SaveRequest>{request});
        Test.stopTest();
        
        // Verify results
        System.assertEquals(true, results[0].success, 'Update should be successful');
        System.assertEquals(1, results[0].updatedRecords.size(), 'Should have updated one record');
        
        // Verify database update
        Project_Material__c updatedMaterial = [
            SELECT Quantity__c FROM Project_Material__c WHERE Id = :existingMaterials[0].Id
        ];
        System.assertEquals(150, updatedMaterial.Quantity__c, 'Quantity should be updated');
    }
@isTest
static void testSaveProjectMaterials_Delete() {
        // Get existing material IDs
        List<Project_Material__c> materialsToDelete = [
            SELECT Id FROM Project_Material__c WHERE Material_Reference_Number__c = 'MAT-002'
        ];
        List<String> deleteIds = new List<String>{materialsToDelete[0].Id};
        
        // Create the request with empty materials list but with delete IDs
        ProjectMaterialController.SaveRequest request = new ProjectMaterialController.SaveRequest();
        request.projectMaterials = new List<Project_Material__c>();
        request.recordIdsToDelete = deleteIds;
        
        Test.startTest();
        List<ProjectMaterialController.SaveResult> results = 
            ProjectMaterialController.saveProjectMaterials(new List<ProjectMaterialController.SaveRequest>{request});
        Test.stopTest();
        
        // Verify results
        System.assertEquals(true, results[0].success, 'Delete should be successful');
        System.assertEquals(1, results[0].deletedCount, 'Should have deleted one record');
        
        // Verify database deletion
        List<Project_Material__c> remainingMaterials = [
            SELECT Id FROM Project_Material__c WHERE Material_Reference_Number__c = 'MAT-002'
        ];
        System.assertEquals(0, remainingMaterials.size(), 'Material should be deleted');
    }
    
    @isTest
    static void testSaveProjectMaterials_MixedOperations() {
        Waiver__c waiver = [SELECT Id FROM Waiver__c LIMIT 1];
        
        // Get existing material to update
        List<Project_Material__c> existingMaterial = [
            SELECT Id, Quantity__c, Total_US_Material_Cost__c, 
                   Total_Non_US_Material_Cost__c, Total_Material_Cost__c
            FROM Project_Material__c 
            WHERE Material_Reference_Number__c = 'MAT-001'
            LIMIT 1
        ];
        existingMaterial[0].Quantity__c = 120;
        
        // Create new material to insert
        Project_Material__c newMaterial = new Project_Material__c(
            Waiver__c = waiver.Id,
            Level__c = '2',
            Material_Reference_Number__c = 'MAT-004',
            Project_Components__c = 'Lumber',
            Quantity__c = 500,
            Unit_of_Measure__c = 'Linear Ft.',
            Non_US_Material_Cost_per_Unit__c = 10,
            US_Material_Cost_per_Unit__c = 15,
            Total_Non_US_Material_Cost__c = 5000,
            Total_US_Material_Cost__c = 7500,
            Total_Material_Cost__c = 12500
        );
        
        // Get ID to delete
        Project_Material__c materialToDelete = [
            SELECT Id FROM Project_Material__c WHERE Material_Reference_Number__c = 'MAT-002' LIMIT 1
        ];
        
        // Combine all materials
        List<Project_Material__c> allMaterials = new List<Project_Material__c>();
        allMaterials.addAll(existingMaterial);
        allMaterials.add(newMaterial);
        
        // Create the request
        ProjectMaterialController.SaveRequest request = new ProjectMaterialController.SaveRequest();
        request.projectMaterials = allMaterials;
        request.recordIdsToDelete = new List<String>{materialToDelete.Id};
        
        Test.startTest();
        List<ProjectMaterialController.SaveResult> results = 
            ProjectMaterialController.saveProjectMaterials(new List<ProjectMaterialController.SaveRequest>{request});
        Test.stopTest();
        
        // Verify results
        System.assertEquals(true, results[0].success, 'Mixed operations should be successful');
        System.assertEquals(1, results[0].insertedRecords.size(), 'Should have inserted one record');
        System.assertEquals(1, results[0].updatedRecords.size(), 'Should have updated one record');
        System.assertEquals(1, results[0].deletedCount, 'Should have deleted one record');
    }
    
    @isTest
    static void testSaveProjectMaterials_ErrorHandling() {
        // Create invalid material (missing required Waiver__c)
        Project_Material__c invalidMaterial = new Project_Material__c(
            Level__c = '1',
            Project_Components__c = 'Invalid Material'
            // Missing required Waiver__c field
        );
        
        // Create the request
        ProjectMaterialController.SaveRequest request = new ProjectMaterialController.SaveRequest();
        request.projectMaterials = new List<Project_Material__c>{invalidMaterial};
        
        Test.startTest();
        List<ProjectMaterialController.SaveResult> results = 
            ProjectMaterialController.saveProjectMaterials(new List<ProjectMaterialController.SaveRequest>{request});
        Test.stopTest();