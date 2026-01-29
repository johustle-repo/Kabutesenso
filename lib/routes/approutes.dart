import 'package:flutter/material.dart';

import '../authentication/authgate.dart';
import '../authentication/forgot-pass.dart';
import '../authentication/login.dart';
import '../authentication/register.dart';
import '../authentication/splashscreen.dart';
import '../authentication/verify-email.dart';

// Cultivator
import '../screens/admin/admin_manage_orders_screen.dart';
import '../screens/admin/admin_system_notifications_screen.dart';
import '../screens/buyer/buyer_cart_screen.dart';
import '../screens/buyer/buyer_notifications_screen.dart';
import '../screens/buyer/buyer_settings_screen.dart';
import '../screens/buyer/marketplace_home_screen.dart';
import '../screens/cultivator/cultivator-homescreen.dart';
import '../screens/cultivator/cultivator_control_screen.dart';
import '../screens/cultivator/cultivator_notifications_screen.dart';
import '../screens/cultivator/cultivator_settings_screen.dart';
import '../screens/cultivator/cultivator_shop_screen.dart';

// Admin
import '../screens/admin/admin_home_screen.dart';
import '../screens/admin/admin_manage_users_screen.dart';
import '../screens/admin/admin_manage_products_screen.dart';
import '../screens/buyer/buyer_orders_screen.dart';

class AppRoutes {
  // Auth
  static const String splash = '/';
  static const String authGate = '/auth-gate';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPass = '/forgot-pass';
  static const String verifyEmail = '/verify-email';

  // Marketplace / Buyers
  static const String marketplaceHome = '/marketplace-home';
  static const String buyerCart = '/buyer-cart';
  static const String buyerOrders = '/buyer-orders';
  static const String buyerNotifications = '/buyer-notifications';
  static const String buyerSettings = '/buyer-settings';


  // Cultivator
  static const String cultivatorHome = '/cultivator-home';
  static const String cultivatorControl = '/cultivator-control';
  static const String cultivatorShop = '/cultivator-shop';
  static const String cultivatorNotifications = '/cultivator-notifications';
  static const String cultivatorSettings = '/cultivator-settings';

  // Admin
  static const String adminHome = '/admin-home';
  static const String adminManageUsers = '/admin-manage-users';
  static const String adminManageProducts = '/admin-manage-products';
  static const String adminManageOrders = '/admin-manage-orders';
  static const String adminSystemNotifications = '/admin-system-notifications';


}

class AppRouter {
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
    // ----------------- AUTH -----------------
      case AppRoutes.splash:
        return _build(const SplashScreen(), settings);
      case AppRoutes.authGate:
        return _build(const AuthGate(), settings);
      case AppRoutes.login:
        return _build(const LoginScreen(), settings);
      case AppRoutes.register:
        return _build(const RegisterScreen(), settings);
      case AppRoutes.forgotPass:
        return _build(const ForgotPassScreen(), settings);
      case AppRoutes.verifyEmail:
        return _build(const VerifyEmailScreen(), settings);

    // ----------------- MARKETPLACE (BUYERS) -----------------
      case AppRoutes.marketplaceHome:
        return _build(const MarketplaceHomeScreen(), settings);
      case AppRoutes.buyerCart:
        return _build(const BuyerCartScreen(), settings);
      case AppRoutes.buyerOrders:
        return _build(const BuyerOrdersScreen(), settings);
      case AppRoutes.buyerNotifications:
        return _build(const BuyerNotificationsScreen(), settings);
      case AppRoutes.buyerSettings:
        return _build(const BuyerSettingsScreen(), settings);




    // ----------------- CULTIVATOR -----------------
      case AppRoutes.cultivatorHome:
        return _build(const CultivatorHomeScreen(), settings);
      case AppRoutes.cultivatorControl:
        return _build(const CultivatorControlScreen(), settings);
      case AppRoutes.cultivatorShop:
        return _build(const CultivatorShopScreen(), settings);
      case AppRoutes.cultivatorNotifications:
        return _build(const CultivatorNotificationsScreen(), settings);
      case AppRoutes.cultivatorSettings:
        return _build(const CultivatorSettingsScreen(), settings);

    // ----------------- ADMIN -----------------
      case AppRoutes.adminHome:
        return _build(const AdminHomeScreen(), settings);
      case AppRoutes.adminManageUsers:
        return _build(const AdminManageUsersScreen(), settings);
      case AppRoutes.adminManageProducts:
        return _build(const AdminManageProductsScreen(), settings);
      case AppRoutes.adminManageOrders:
        return _build(const AdminManageOrdersScreen(), settings);
      case AppRoutes.adminSystemNotifications:
        return _build(const AdminSystemNotificationsScreen(), settings);


    // ----------------- DEFAULT -----------------
      default:
        return _build(
          const Scaffold(
            body: Center(child: Text('Route not found')),
          ),
          settings,
        );
    }
  }

  static MaterialPageRoute _build(Widget child, RouteSettings settings) {
    return MaterialPageRoute(
      builder: (_) => child,
      settings: settings,
    );
  }
}
