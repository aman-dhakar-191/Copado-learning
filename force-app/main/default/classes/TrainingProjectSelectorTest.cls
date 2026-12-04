@IsTest
private class TrainingProjectSelectorTest {

    @TestSetup
    static void makeData() {
        Database.insert(new List<Training_Project__c>{
            new Training_Project__c(Name = 'Beta', Project_Status__c = 'In Progress',
                Start_Date__c = Date.today().addDays(-2), Description__c = 'Beta rollout'),
            new Training_Project__c(Name = 'Alpha', Project_Status__c = 'In Progress',
                Start_Date__c = Date.today().addDays(-5)),
            new Training_Project__c(Name = 'Gamma', Project_Status__c = 'In Progress'),
            new Training_Project__c(Name = 'Delta', Project_Status__c = 'On Hold')
        }, AccessLevel.SYSTEM_MODE);
    }

    @IsTest
    static void selectByIdsReturnsTheRequestedRecords() {
        Training_Project__c beta = [SELECT Id FROM Training_Project__c WHERE Name = 'Beta' WITH SYSTEM_MODE];
        List<Training_Project__c> result = new TrainingProjectSelector().selectByIds(new Set<Id>{ beta.Id });
        Assert.areEqual(1, result.size());
        Assert.areEqual('Beta', result[0].Name);
        Assert.areEqual('Beta rollout', result[0].Description__c);
    }

    @IsTest
    static void selectByIdsReturnsNothingForEmptyInput() {
        TrainingProjectSelector selector = new TrainingProjectSelector();
        Assert.areEqual(0, selector.selectByIds(null).size());
        Assert.areEqual(0, selector.selectByIds(new Set<Id>()).size());
    }

    @IsTest
    static void selectByStatusOrdersByStartDateThenName() {
        List<Training_Project__c> result = new TrainingProjectSelector().selectByStatus('In Progress');
        Assert.areEqual(3, result.size());
        Assert.areEqual('Alpha', result[0].Name, 'Earliest Start Date first');
        Assert.areEqual('Beta', result[1].Name);
        Assert.areEqual('Gamma', result[2].Name, 'No Start Date last');
        Assert.areEqual(0, new TrainingProjectSelector().selectByStatus(' ').size());
    }

    @IsTest
    static void countByStatusGroupsProjects() {
        Database.insert(new Training_Project__c(Name = 'No status'), AccessLevel.SYSTEM_MODE);
        Map<String, Integer> counts = new TrainingProjectSelector().countByStatus();
        Assert.areEqual(3, counts.get('In Progress'));
        Assert.areEqual(1, counts.get('On Hold'));
        Assert.isTrue(counts.containsKey('Not Started'), 'A project with no status counts as Not Started');
        Assert.isFalse(counts.containsKey('Completed'));
    }
}
