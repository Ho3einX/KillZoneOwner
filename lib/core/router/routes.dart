/// Route paths.
abstract final class Routes {
  static const splash = '/splash';
  static const login = '/login';
  static const forcePassword = '/force-password';

  static const dashboard = '/dashboard';
  static const staff = '/staff';
  static const security = '/security';
  static const settings = '/settings';
  static const more = '/more';

  static String admin(String id) => '/staff/admins/$id';
  static const roleNew = '/staff/roles/new';
  static String role(int id) => '/staff/roles/$id';

  static const sessions = '/security/sessions';
  static String sessionsFor(String accountType, String accountId) =>
      '/security/sessions?account_type=$accountType&account_id=$accountId';

  static const modules = '/settings/modules';
  static const tools = '/settings/tools';
  static String settingsGroup(String group) => '/settings/groups/$group';

  static const rankTiers = '/more/rank-tiers';
  static const seasons = '/more/seasons';
  static const ticketCategories = '/more/ticket-categories';
  static const appReleases = '/more/app-releases';
  static const profile = '/more/profile';
  static const changePassword = '/more/change-password';
}
