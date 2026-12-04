/**
 * Business rules for Training_Project__c: which status changes are allowed,
 * what a valid project looks like, and moving projects between statuses.
 */
public with sharing class TrainingProjectService {

    public static final String STATUS_NOT_STARTED = 'Not Started';
    public static final String STATUS_IN_PROGRESS = 'In Progress';
    public static final String STATUS_COMPLETED = 'Completed';
    public static final String STATUS_ON_HOLD = 'On Hold';

    private static final Map<String, Set<String>> ALLOWED_TRANSITIONS = new Map<String, Set<String>>{
        STATUS_NOT_STARTED => new Set<String>{ STATUS_IN_PROGRESS, STATUS_ON_HOLD },
        STATUS_IN_PROGRESS => new Set<String>{ STATUS_COMPLETED, STATUS_ON_HOLD },
        STATUS_ON_HOLD => new Set<String>{ STATUS_IN_PROGRESS },
        STATUS_COMPLETED => new Set<String>()
    };

    /**
     * True when a project may move from one status to another. A blank current
     * status is treated as Not Started; staying on the same status is allowed.
     */
    public static Boolean isValidTransition(String fromStatus, String toStatus) {
        if (String.isBlank(toStatus) || !ALLOWED_TRANSITIONS.containsKey(toStatus)) {
            return false;
        }
        String current = String.isBlank(fromStatus) ? STATUS_NOT_STARTED : fromStatus;
        if (current == toStatus) {
            return true;
        }
        Set<String> allowed = ALLOWED_TRANSITIONS.get(current);
        return allowed != null && allowed.contains(toStatus);
    }

    /**
     * Returns the problems with a project, or an empty list when it is valid.
     */
    public static List<String> validate(Training_Project__c project) {
        List<String> errors = new List<String>();
        if (project == null) {
            errors.add('A project is required.');
            return errors;
        }
        if (String.isBlank(project.Name)) {
            errors.add('Project Name is required.');
        }
        String status = String.isBlank(project.Project_Status__c) ? STATUS_NOT_STARTED : project.Project_Status__c;
        if ((status == STATUS_IN_PROGRESS || status == STATUS_COMPLETED) && project.Start_Date__c == null) {
            errors.add('Start Date is required once a project is In Progress or Completed.');
        }
        if (status == STATUS_NOT_STARTED && project.Start_Date__c != null && project.Start_Date__c < Date.today()) {
            errors.add('A project that has not started cannot have a Start Date in the past.');
        }
        return errors;
    }

    /**
     * Trims a client reference, upper-cases it and joins its words with hyphens,
     * so "  acme  corp " becomes "ACME-CORP". Blank values become null.
     */
    public static String normalizeClientReference(String value) {
        if (String.isBlank(value)) {
            return null;
        }
        return value.trim().toUpperCase().replaceAll('\\s+', '-');
    }

    /**
     * Moves the given projects to a new status where that change is allowed, and
     * fills in today's Start Date when a project starts without one. Projects
     * already on that status, or that may not move to it, are left alone.
     * Returns how many projects were updated.
     */
    public static Integer moveToStatus(Set<Id> projectIds, String targetStatus) {
        if (String.isBlank(targetStatus) || !ALLOWED_TRANSITIONS.containsKey(targetStatus)) {
            throw new IllegalArgumentException('Unknown project status: ' + targetStatus);
        }
        List<Training_Project__c> toUpdate = new List<Training_Project__c>();
        for (Training_Project__c project : new TrainingProjectSelector().selectByIds(projectIds)) {
            String current = String.isBlank(project.Project_Status__c) ? STATUS_NOT_STARTED : project.Project_Status__c;
            if (current == targetStatus || !isValidTransition(current, targetStatus)) {
                continue;
            }
            project.Project_Status__c = targetStatus;
            if (project.Start_Date__c == null
                    && (targetStatus == STATUS_IN_PROGRESS || targetStatus == STATUS_COMPLETED)) {
                project.Start_Date__c = Date.today();
            }
            toUpdate.add(project);
        }
        if (!toUpdate.isEmpty()) {
            Database.update(toUpdate, AccessLevel.SYSTEM_MODE);
        }
        return toUpdate.size();
    }
}
