@IsTest
private class TrainingProjectServiceTest {

    @TestSetup
    static void makeData() {
        Database.insert(new List<Training_Project__c>{
            new Training_Project__c(Name = 'Fresh', Project_Status__c = TrainingProjectService.STATUS_NOT_STARTED),
            new Training_Project__c(Name = 'Running', Project_Status__c = TrainingProjectService.STATUS_IN_PROGRESS,
                Start_Date__c = Date.today().addDays(-10)),
            new Training_Project__c(Name = 'Paused', Project_Status__c = TrainingProjectService.STATUS_ON_HOLD),
            new Training_Project__c(Name = 'Done', Project_Status__c = TrainingProjectService.STATUS_COMPLETED,
                Start_Date__c = Date.today().addDays(-30))
        }, AccessLevel.SYSTEM_MODE);
    }

    private static Map<String, Training_Project__c> projectsByName() {
        Map<String, Training_Project__c> byName = new Map<String, Training_Project__c>();
        for (Training_Project__c p : [SELECT Id, Name, Project_Status__c, Start_Date__c FROM Training_Project__c WITH SYSTEM_MODE]) {
            byName.put(p.Name, p);
        }
        return byName;
    }

    @IsTest
    static void isValidTransitionAllowsTheDefinedPaths() {
        Assert.isTrue(TrainingProjectService.isValidTransition('Not Started', 'In Progress'));
        Assert.isTrue(TrainingProjectService.isValidTransition('Not Started', 'On Hold'));
        Assert.isTrue(TrainingProjectService.isValidTransition('In Progress', 'Completed'));
        Assert.isTrue(TrainingProjectService.isValidTransition('On Hold', 'In Progress'));
        Assert.isTrue(TrainingProjectService.isValidTransition('Completed', 'Completed'), 'Staying put is allowed');
        Assert.isTrue(TrainingProjectService.isValidTransition(null, 'In Progress'), 'Blank counts as Not Started');
    }

    @IsTest
    static void isValidTransitionRejectsOtherPaths() {
        Assert.isFalse(TrainingProjectService.isValidTransition('Not Started', 'Completed'));
        Assert.isFalse(TrainingProjectService.isValidTransition('Completed', 'In Progress'));
        Assert.isFalse(TrainingProjectService.isValidTransition('On Hold', 'Completed'));
        Assert.isFalse(TrainingProjectService.isValidTransition('In Progress', null));
        Assert.isFalse(TrainingProjectService.isValidTransition('In Progress', 'Cancelled'));
        Assert.isFalse(TrainingProjectService.isValidTransition('Archived', 'In Progress'));
    }

    @IsTest
    static void validateAcceptsAValidProject() {
        Training_Project__c project = new Training_Project__c(Name = 'Ok',
            Project_Status__c = 'In Progress', Start_Date__c = Date.today());
        Assert.areEqual(0, TrainingProjectService.validate(project).size());
    }

    @IsTest
    static void validateReportsEachProblem() {
        Assert.areEqual(new List<String>{ 'A project is required.' }, TrainingProjectService.validate(null));

        List<String> errors = TrainingProjectService.validate(
            new Training_Project__c(Project_Status__c = 'Completed'));
        Assert.areEqual(2, errors.size(), String.valueOf(errors));
        Assert.areEqual('Project Name is required.', errors[0]);
        Assert.isTrue(errors[1].startsWith('Start Date is required'), errors[1]);

        errors = TrainingProjectService.validate(
            new Training_Project__c(Name = 'Late', Start_Date__c = Date.today().addDays(-1)));
        Assert.areEqual(1, errors.size(), String.valueOf(errors));
        Assert.isTrue(errors[0].contains('cannot have a Start Date in the past'), errors[0]);
    }

    @IsTest
    static void normalizeClientReferenceCleansValues() {
        Assert.areEqual('ACME-CORP', TrainingProjectService.normalizeClientReference('  acme   corp '));
        Assert.areEqual('INK-42', TrainingProjectService.normalizeClientReference('ink-42'));
        Assert.isNull(TrainingProjectService.normalizeClientReference('   '));
        Assert.isNull(TrainingProjectService.normalizeClientReference(null));
    }

    @IsTest
    static void moveToStatusStartsOnlyProjectsThatMayStart() {
        Map<String, Training_Project__c> byName = projectsByName();
        Set<Id> ids = new Map<Id, Training_Project__c>(byName.values()).keySet();

        Test.startTest();
        Integer updated = TrainingProjectService.moveToStatus(ids, TrainingProjectService.STATUS_IN_PROGRESS);
        Test.stopTest();

        Assert.areEqual(2, updated, 'Fresh and Paused start; Running is already going; Done cannot restart');
        Map<String, Training_Project__c> after = projectsByName();
        Assert.areEqual('In Progress', after.get('Fresh').Project_Status__c);
        Assert.areEqual(Date.today(), after.get('Fresh').Start_Date__c, 'Start Date is filled in');
        Assert.areEqual('In Progress', after.get('Paused').Project_Status__c);
        Assert.areEqual(Date.today().addDays(-10), after.get('Running').Start_Date__c, 'Existing Start Date kept');
        Assert.areEqual('Completed', after.get('Done').Project_Status__c);
    }

    @IsTest
    static void moveToStatusCompletesARunningProject() {
        Id runningId = projectsByName().get('Running').Id;
        Assert.areEqual(1, TrainingProjectService.moveToStatus(new Set<Id>{ runningId }, 'Completed'));
        Assert.areEqual('Completed',
            [SELECT Project_Status__c FROM Training_Project__c WHERE Id = :runningId WITH SYSTEM_MODE].Project_Status__c);
    }

    @IsTest
    static void moveToStatusHandlesEmptyInputAndBadStatus() {
        Assert.areEqual(0, TrainingProjectService.moveToStatus(new Set<Id>(), 'On Hold'));
        Assert.areEqual(0, TrainingProjectService.moveToStatus(null, 'On Hold'));
        try {
            TrainingProjectService.moveToStatus(new Set<Id>(), 'Cancelled');
            Assert.fail('Expected an IllegalArgumentException');
        } catch (IllegalArgumentException e) {
            Assert.isTrue(e.getMessage().contains('Cancelled'), e.getMessage());
        }
    }
}
