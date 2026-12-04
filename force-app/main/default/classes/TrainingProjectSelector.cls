/**
 * Queries for Training_Project__c records, kept in one place so the service
 * logic stays free of SOQL. Queries run in user mode, so the running user's
 * object and field access is enforced.
 */
public inherited sharing class TrainingProjectSelector {

    public List<Training_Project__c> selectByIds(Set<Id> projectIds) {
        if (projectIds == null || projectIds.isEmpty()) {
            return new List<Training_Project__c>();
        }
        return [
            SELECT Id, Name, Project_Status__c, Start_Date__c, Client_Reference__c, Description__c
            FROM Training_Project__c
            WHERE Id IN :projectIds
            WITH USER_MODE
        ];
    }

    public List<Training_Project__c> selectByStatus(String status) {
        if (String.isBlank(status)) {
            return new List<Training_Project__c>();
        }
        return [
            SELECT Id, Name, Project_Status__c, Start_Date__c, Client_Reference__c
            FROM Training_Project__c
            WHERE Project_Status__c = :status
            WITH USER_MODE
            ORDER BY Start_Date__c ASC NULLS LAST, Name ASC
        ];
    }

    /**
     * Number of projects per status. Projects with no status count as Not Started.
     */
    public Map<String, Integer> countByStatus() {
        Map<String, Integer> counts = new Map<String, Integer>();
        for (AggregateResult row : [
            SELECT Project_Status__c projectStatus, COUNT(Id) total
            FROM Training_Project__c
            WITH USER_MODE
            GROUP BY Project_Status__c
        ]) {
            String status = (String) row.get('projectStatus');
            if (String.isBlank(status)) {
                status = TrainingProjectService.STATUS_NOT_STARTED;
            }
            Integer current = counts.containsKey(status) ? counts.get(status) : 0;
            counts.put(status, current + (Integer) row.get('total'));
        }
        return counts;
    }
}
