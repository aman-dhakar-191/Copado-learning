@IsTest
private class TrainingProjectSelectorTest {

    @TestSetup
    static void makeData() {
        TrainingProjectTestData.createUsers();
        System.runAs(TrainingProjectTestData.accessUser()) {
            insert new List<Training_Project__c>{
                new Training_Project__c(Name = 'Beta', Project_Status__c = 'In Progress',
                    Start_Date__c = Date.today().addDays(-2), Client_Reference__c = 'ACME-1',
                    Description__c = 'Beta rollout'),
                new Training_Project__c(Name = 'Alpha', Project_Status__c = 'In Progress',
                    Start_Date__c = Date.today().addDays(-5)),
                new Training_Project__c(Name = 'Gamma', Project_Status__c = 'In Progress'),
                new Training_Project__c(Name = 'Delta', Project_Status__c = 'On Hold')
            };
        }
    }

    @IsTest
    static void selectByIdsReturnsTheRequestedRecords() {
        System.runAs(TrainingProjectTestData.accessUser()) {
            Training_Project__c beta = [SELECT Id FROM Training_Project__c WHERE Name = 'Beta'];
            List<Training_Project__c> result = new TrainingProjectSelector().selectByIds(new Set<Id>{ beta.Id });
            Assert.areEqual(1, result.size());
            Assert.areEqual('Beta', result[0].Name);
            Assert.areEqual('ACME-1', result[0].Client_Reference__c);
            Assert.areEqual('Beta rollout', result[0].Description__c);
        }
    }

    @IsTest
    static void selectByIdsReturnsNothingForEmptyInput() {
        System.runAs(TrainingProjectTestData.accessUser()) {
            TrainingProjectSelector selector = new TrainingProjectSelector();
            Assert.areEqual(0, selector.selectByIds(null).size());
            Assert.areEqual(0, selector.selectByIds(new Set<Id>()).size());
        }
    }

    @IsTest
    static void selectByStatusOrdersByStartDateThenName() {
        System.runAs(TrainingProjectTestData.accessUser()) {
            List<Training_Project__c> result = new TrainingProjectSelector().selectByStatus('In Progress');
            Assert.areEqual(3, result.size());
            Assert.areEqual('Alpha', result[0].Name, 'Earliest Start Date first');
            Assert.areEqual('Beta', result[1].Name);
            Assert.areEqual('Gamma', result[2].Name, 'No Start Date last');
            Assert.areEqual(0, new TrainingProjectSelector().selectByStatus(' ').size());
        }
    }

    @IsTest
    static void countByStatusGroupsProjects() {
        System.runAs(TrainingProjectTestData.accessUser()) {
            insert new Training_Project__c(Name = 'No status');
            Map<String, Integer> counts = new TrainingProjectSelector().countByStatus();
            Assert.areEqual(3, counts.get('In Progress'));
            Assert.areEqual(1, counts.get('On Hold'));
            Assert.isTrue(counts.containsKey('Not Started'), 'A project with no status counts as Not Started');
            Assert.isFalse(counts.containsKey('Completed'));
        }
    }

    @IsTest
    static void queriesFailForAUserWithoutAccess() {
        Boolean blocked = false;
        System.runAs(TrainingProjectTestData.noAccessUser()) {
            try {
                new TrainingProjectSelector().selectByStatus('In Progress');
            } catch (Exception e) {
                blocked = true;
            }
        }
        Assert.isTrue(blocked, 'User mode should stop a user with no Training Project access');
    }
}
