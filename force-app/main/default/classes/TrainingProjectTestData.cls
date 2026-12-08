/**
 * Test users for Training Project tests: one with the Training Project Access
 * permission set, and one without it.
 */
@IsTest
public class TrainingProjectTestData {

    public static final String PERMISSION_SET = 'Training_Project_Access';
    private static final String ACCESS_LAST_NAME = 'TP Access Tester';
    private static final String NO_ACCESS_LAST_NAME = 'TP No Access Tester';

    /** Creates both test users. Call from a @TestSetup method. */
    public static void createUsers() {
        Profile standard = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User withAccess = newUser(standard.Id, ACCESS_LAST_NAME, 'tpacc');
        User withoutAccess = newUser(standard.Id, NO_ACCESS_LAST_NAME, 'tpnoacc');
        // Setup objects go in their own runAs block, so tests can insert records afterwards.
        System.runAs(new User(Id = UserInfo.getUserId())) {
            insert new List<User>{ withAccess, withoutAccess };
            PermissionSet ps = [SELECT Id FROM PermissionSet WHERE Name = :PERMISSION_SET LIMIT 1];
            insert new PermissionSetAssignment(AssigneeId = withAccess.Id, PermissionSetId = ps.Id);
        }
    }

    /** The user who has Training Project Access. */
    public static User accessUser() {
        return [SELECT Id FROM User WHERE LastName = :ACCESS_LAST_NAME LIMIT 1];
    }

    /** A user with no access to Training Projects. */
    public static User noAccessUser() {
        return [SELECT Id FROM User WHERE LastName = :NO_ACCESS_LAST_NAME LIMIT 1];
    }

    private static User newUser(Id profileId, String lastName, String alias) {
        String unique = alias + DateTime.now().getTime() + Math.abs(Crypto.getRandomInteger());
        return new User(
            ProfileId = profileId,
            LastName = lastName,
            Alias = alias,
            Email = unique + '@example.com',
            Username = unique + '@example.com.tptest',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'Asia/Kolkata'
        );
    }
}
