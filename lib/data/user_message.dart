import '../strings_sv.dart';
import 'app_update/app_update_service.dart';
import 'auth/auth_repository.dart';
import 'product_lookup/lookup_http_client.dart';
import '../domain/product_lookup_result.dart';
import 'sync/cloud_sync.dart';
import 'team/team_repository.dart';

/// Maps a thrown error to text that is safe to show to a user.
///
/// Exceptions that already carry a localized message are passed through;
/// anything else keeps its type behind the generic prefix so debugging stays
/// possible without leaking raw English SDK text into a Swedish UI.
String userMessage(Object error) {
  if (error is TeamException) return error.message;
  if (error is AuthFailure) return error.message;
  if (error is CloudSyncException) return error.message;
  if (error is AppUpdateException) return error.message;
  if (error is ProductLookupException) return error.message;
  if (error is ProductLookupHttpException) return error.message;
  return '${StringsSv.errorPrefix}$error';
}
