import 'dart:async';

import 'package:coozy_the_cafe/packages/activity_tracking/coozy_activity_tracking.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../domain/entities/business_profile_entity.dart';

abstract class BusinessProfileLocalDataSource {
  Future<BusinessProfileEntity> getBusinessProfile();
  Future<void> saveBusinessProfile(BusinessProfileEntity profile);
}

class BusinessProfileLocalDataSourceImpl
    implements BusinessProfileLocalDataSource {
  final SharedPreferences? sharedPreferences;

  BusinessProfileLocalDataSourceImpl({this.sharedPreferences});

  Future<SharedPreferences> _getPrefs() async {
    return sharedPreferences ?? await SharedPreferences.getInstance();
  }

  @override
  Future<BusinessProfileEntity> getBusinessProfile() async {
    final prefs = await _getPrefs();
    final jsonStr = prefs.getString(
      shared.PreferencesKeys.businessProfileInfo.name,
    );
    if (jsonStr != null && jsonStr.isNotEmpty) {
      return BusinessProfileEntity.fromJson(jsonStr);
    }
    return BusinessProfileEntity.defaultProfile();
  }

  @override
  Future<void> saveBusinessProfile(BusinessProfileEntity profile) async {
    final previous = await getBusinessProfile();
    final prefs = await _getPrefs();
    await prefs.setString(
      shared.PreferencesKeys.businessProfileInfo.name,
      profile.toJson(),
    );
    unawaited(
      ActivityTracker.recordBestEffort(
        operationType: ActivityOperationType.update,
        module: ActivityModule.settings.dbKey,
        entityType: 'business_profile',
        title: 'Updated business profile: ${profile.cafeName}',
        summary: 'Saved cafe profile & receipt branding configuration.',
        diffItems: ActivityTracker.buildChangedDiff([
          (
            field: 'cafeName',
            before: previous.cafeName,
            after: profile.cafeName,
          ),
          (field: 'phone', before: previous.phone, after: profile.phone),
          (field: 'email', before: previous.email, after: profile.email),
          (field: 'address', before: previous.address, after: profile.address),
          (
            field: 'receiptFooterMessage',
            before: previous.receiptFooterMessage,
            after: profile.receiptFooterMessage,
          ),
        ]),
      ),
    );
  }
}
