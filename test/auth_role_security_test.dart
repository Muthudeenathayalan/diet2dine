import 'package:flutter_test/flutter_test.dart';
import 'package:diet2dine/core/constants/app_constants.dart';
import 'package:diet2dine/features/auth/models/user_model.dart';
import 'package:diet2dine/features/auth/repositories/auth_repository.dart';

void main() {
  group('Auth & Role Security Tests (Module 1)', () {
    test('UserModel never elevates privilege via email or displayName', () {
      const attackerUser = UserModel(
        uid: 'attacker_1',
        email: 'admin.dietitian@evil.com',
        displayName: 'Dr. Ananya Sarah Admin',
        role: 'user',
      );

      expect(attackerUser.isStaff, isFalse);
      expect(attackerUser.isAdmin, isFalse);
      expect(attackerUser.isSuperAdmin, isFalse);
      expect(attackerUser.isDietitian, isFalse);
      expect(attackerUser.isPatient, isTrue);
    });

    test('UserModel distinguishes Super Admin, Dietitian, and Patient roles', () {
      const superAdmin = UserModel(
        uid: 'sa_1',
        email: 'sa@clinic.com',
        displayName: 'Clinic Director',
        role: AppConstants.roleSuperAdmin,
      );
      const dietitian = UserModel(
        uid: 'rd_1',
        email: 'rd@clinic.com',
        displayName: 'Clinical Dietitian',
        role: AppConstants.roleDietitian,
      );
      const legacyAdmin = UserModel(
        uid: 'adm_1',
        email: 'adm@clinic.com',
        displayName: 'Legacy Admin',
        role: AppConstants.roleAdmin,
      );

      expect(superAdmin.isSuperAdmin, isTrue);
      expect(superAdmin.isDietitian, isFalse);
      expect(superAdmin.isStaff, isTrue);
      expect(superAdmin.roleLabel, 'Super Admin');

      expect(dietitian.isSuperAdmin, isFalse);
      expect(dietitian.isDietitian, isTrue);
      expect(dietitian.isStaff, isTrue);
      expect(dietitian.roleLabel, 'Nutritionist');

      expect(legacyAdmin.isSuperAdmin, isTrue);
      expect(legacyAdmin.isStaff, isTrue);
    });

    test('resolveRoleFromClaims resolves strictly from custom claims', () {
      expect(
        AuthRepository.resolveRoleFromClaims({'super_admin': true}),
        AppConstants.roleSuperAdmin,
      );
      expect(
        AuthRepository.resolveRoleFromClaims({'role': 'super_admin'}),
        AppConstants.roleSuperAdmin,
      );
      expect(
        AuthRepository.resolveRoleFromClaims({'admin': true}),
        AppConstants.roleSuperAdmin,
      );
      expect(
        AuthRepository.resolveRoleFromClaims({'role': 'dietitian'}),
        AppConstants.roleDietitian,
      );
      expect(
        AuthRepository.resolveRoleFromClaims({'dietitian': true}),
        AppConstants.roleDietitian,
      );
      expect(
        AuthRepository.resolveRoleFromClaims({}),
        AppConstants.roleUser,
      );
      expect(
        AuthRepository.resolveRoleFromClaims(null),
        AppConstants.roleUser,
      );
    });
  });
}
