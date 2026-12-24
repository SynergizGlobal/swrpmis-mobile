import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:swr_pmis_mobile/src/app/router/app_page.dart';
import 'package:swr_pmis_mobile/src/app/router/go_router_refresh.dart';
import 'package:swr_pmis_mobile/src/core/network/dio_client.dart';
import 'package:swr_pmis_mobile/src/core/app_update/app_update_host.dart';
import 'package:swr_pmis_mobile/src/core/navigation/app_system_back.dart';
import 'package:swr_pmis_mobile/src/core/navigation/module_catalog.dart';
import 'package:swr_pmis_mobile/src/core/notifications/notification_route_resolver.dart';
import 'package:swr_pmis_mobile/src/core/notifications/pending_notification_location.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_dialog.dart';
import 'package:swr_pmis_mobile/src/features/auth/domain/entities/auth_session.dart';
import 'package:swr_pmis_mobile/src/features/auth/presentation/controllers/auth_controller.dart';
import 'package:swr_pmis_mobile/src/features/auth/presentation/pages/forgot_password_page.dart';
import 'package:swr_pmis_mobile/src/features/auth/presentation/pages/login_page.dart';
import 'package:swr_pmis_mobile/src/features/dashboard/presentation/home/home_page.dart';
import 'package:swr_pmis_mobile/src/features/splash/presentation/pages/splash_page.dart';
import 'package:swr_pmis_mobile/src/features/design/presentation/pages/add_design_form_page.dart';
import 'package:swr_pmis_mobile/src/features/design/presentation/pages/design_drawing_page.dart';
import 'package:swr_pmis_mobile/src/features/p6_updates/presentation/pages/p6_updates_page.dart';
import 'package:swr_pmis_mobile/src/features/utility_shifting/presentation/pages/add_utility_shifting_form_page.dart';
import 'package:swr_pmis_mobile/src/features/utility_shifting/presentation/pages/utility_shifting_page.dart';
import 'package:swr_pmis_mobile/src/features/issues/presentation/pages/add_issue_form_page.dart';
import 'package:swr_pmis_mobile/src/features/issues/presentation/pages/issues_page.dart';
import 'package:swr_pmis_mobile/src/features/contracts/presentation/pages/add_contract_form_page.dart';
import 'package:swr_pmis_mobile/src/features/contracts/presentation/pages/contracts_page.dart';
import 'package:swr_pmis_mobile/src/features/contractors/presentation/pages/add_contractor_form_page.dart';
import 'package:swr_pmis_mobile/src/features/contractors/presentation/pages/contractors_page.dart';
import 'package:swr_pmis_mobile/src/features/projects/presentation/pages/add_project_form_page.dart';
import 'package:swr_pmis_mobile/src/features/projects/presentation/pages/projects_page.dart';
import 'package:swr_pmis_mobile/src/features/structure_form/presentation/pages/structure_form_page.dart';
import 'package:swr_pmis_mobile/src/features/structure_form/presentation/pages/update_structure_form_page.dart';
import 'package:swr_pmis_mobile/src/features/structures/presentation/pages/add_structure_form_page.dart';
import 'package:swr_pmis_mobile/src/features/structures/presentation/pages/structures_page.dart';
import 'package:swr_pmis_mobile/src/features/material_receipts/presentation/pages/material_receipt_form_page.dart';
import 'package:swr_pmis_mobile/src/features/material_receipts/presentation/pages/material_receipts_page.dart';
import 'package:swr_pmis_mobile/src/features/ncr_observations/presentation/pages/ncr_observation_detail_page.dart';
import 'package:swr_pmis_mobile/src/features/ncr_observations/presentation/pages/ncr_observations_page.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_models.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/presentation/pages/activity_register_clear_actuals_page.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/presentation/pages/activity_register_edit_page.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/presentation/pages/activity_register_page.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/presentation/pages/activity_register_revisions_page.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/presentation/pages/activity_register_view_page.dart';
import 'package:swr_pmis_mobile/src/features/quality_test_register/presentation/pages/quality_test_register_detail_page.dart';
import 'package:swr_pmis_mobile/src/features/quality_test_register/presentation/pages/quality_test_register_page.dart';
import 'package:swr_pmis_mobile/src/features/quality_test_register/presentation/pages/quality_test_register_traceability_page.dart';
import 'package:swr_pmis_mobile/src/features/mail/domain/mail_compose.dart';
import 'package:swr_pmis_mobile/src/features/mail/domain/mail_list.dart';
import 'package:swr_pmis_mobile/src/features/mail/presentation/pages/mail_compose_page.dart';
import 'package:swr_pmis_mobile/src/features/mail/presentation/pages/mail_module_page.dart';
import 'package:swr_pmis_mobile/src/features/mail/presentation/pages/mail_repository_page.dart';
import 'package:swr_pmis_mobile/src/features/modules/presentation/pages/module_grid_page.dart';
import 'package:swr_pmis_mobile/src/features/modules/presentation/pages/module_placeholder_page.dart';
import 'package:swr_pmis_mobile/src/features/modules/presentation/pages/update_forms_page.dart';
import 'package:swr_pmis_mobile/src/features/more/presentation/pages/more_page.dart';
import 'package:swr_pmis_mobile/src/features/codes_manuals/presentation/pages/codes_manuals_page.dart';
import 'package:swr_pmis_mobile/src/features/rdso/domain/rdso_list.dart';
import 'package:swr_pmis_mobile/src/features/rdso/presentation/pages/rdso_drawing_detail_page.dart';
import 'package:swr_pmis_mobile/src/features/rdso/presentation/pages/rdso_library_page.dart';
import 'package:swr_pmis_mobile/src/features/rdso/presentation/pages/rdso_revision_monitor_page.dart';
import 'package:swr_pmis_mobile/src/features/profile/presentation/pages/profile_page.dart';
import 'package:swr_pmis_mobile/src/features/reports/presentation/pages/activities_export_page.dart';
import 'package:swr_pmis_mobile/src/features/reports/presentation/pages/bg_contractual_letters_page.dart';
import 'package:swr_pmis_mobile/src/features/reports/presentation/pages/bg_insurance_report_page.dart';
import 'package:swr_pmis_mobile/src/features/reports/presentation/pages/contract_completion_report_page.dart';
import 'package:swr_pmis_mobile/src/features/reports/presentation/pages/contract_detail_report_page.dart';
import 'package:swr_pmis_mobile/src/features/reports/presentation/pages/doc_contractual_letters_page.dart';
import 'package:swr_pmis_mobile/src/features/reports/presentation/pages/insurance_contractual_letters_page.dart';
import 'package:swr_pmis_mobile/src/features/reports/presentation/pages/issue_details_report_page.dart';
import 'package:swr_pmis_mobile/src/features/reports/presentation/pages/land_acquisition_report_page.dart';
import 'package:swr_pmis_mobile/src/features/reports/presentation/pages/list_of_contracts_report_page.dart';
import 'package:swr_pmis_mobile/src/features/reports/presentation/pages/pending_issues_report_page.dart';
import 'package:swr_pmis_mobile/src/features/reports/presentation/pages/quality_control_summary_report_page.dart';
import 'package:swr_pmis_mobile/src/features/reports/presentation/pages/report_placeholder_page.dart';
import 'package:swr_pmis_mobile/src/features/reports/presentation/pages/rfi_summary_report_page.dart';
import 'package:swr_pmis_mobile/src/features/reports/presentation/pages/utility_shifting_report_page.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_user_role.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/pages/rfi_inspection_flow_page.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/pages/rfi_page.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/pages/rfi_section_page.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/providers/rfi_inspection_flow_provider.dart';
import 'package:swr_pmis_mobile/src/features/reports/presentation/pages/reports_page.dart';
import 'package:swr_pmis_mobile/src/features/offline/presentation/offline_sync_page.dart';
import 'package:swr_pmis_mobile/src/features/settings/presentation/pages/privacy_policy_page.dart';
import 'package:swr_pmis_mobile/src/features/settings/presentation/pages/settings_page.dart';
import 'package:swr_pmis_mobile/src/features/shell/presentation/app_shell.dart';
import 'package:swr_pmis_mobile/src/features/works/presentation/pages/daily_progress_page.dart';
import 'package:swr_pmis_mobile/src/features/works/presentation/pages/exception_report_detail_page.dart';
import 'package:swr_pmis_mobile/src/features/works/presentation/pages/exception_report_page.dart';
import 'package:swr_pmis_mobile/src/features/works/presentation/pages/execution_progress_page.dart';
import 'package:swr_pmis_mobile/src/features/works/presentation/pages/project_overview_page.dart';
import 'package:swr_pmis_mobile/src/features/works/presentation/pages/site_images_page.dart';
import 'package:swr_pmis_mobile/src/features/works/presentation/pages/works_page.dart';

final goRouterRefreshProvider = Provider<GoRouterRefresh>((ref) {
  final GoRouterRefresh notifier = GoRouterRefresh();
  ref.listen<AsyncValue<AuthSession?>>(authControllerProvider, (
    AsyncValue<AuthSession?>? previous,
    AsyncValue<AuthSession?> next,
  ) {
    notifier.notifyAuthChanged();
  });
  ref.listen<bool>(sessionExpiredProvider, (bool? prev, bool next) {
    if (next) {
      ref.read(sessionExpiredProvider.notifier).state = false;
      ref.read(authControllerProvider.notifier).logout();
    }
  });
  return notifier;
});

final appRouterProvider = Provider<GoRouter>((ref) {
  final GoRouterRefresh refresh = ref.watch(goRouterRefreshProvider);
  return GoRouter(
    navigatorKey: AppDialog.navigatorKey,
    initialLocation: SplashPage.routePath,
    refreshListenable: refresh,
    redirect: (BuildContext context, GoRouterState state) {
      final ProviderContainer container = ProviderScope.containerOf(context);
      final bool loggedIn =
          container.read(authControllerProvider).valueOrNull != null;
      final String loc = state.matchedLocation;
      final bool onSplash = loc == SplashPage.routePath;
      final bool isPublic =
          onSplash ||
          loc == LoginPage.routePath ||
          loc == ForgotPasswordPage.routePath;
      if (!loggedIn && !isPublic) {
        return LoginPage.routePath;
      }
      // Splash owns its own exit navigation so the Lottie can finish.
      if (onSplash) {
        return null;
      }
      if (loggedIn) {
        final PendingNotificationNav? pending = container.read(
          pendingNotificationNavProvider,
        );
        if (pending != null) {
          container.read(pendingNotificationNavProvider.notifier).state = null;
          final AuthSession? session = container
              .read(authControllerProvider)
              .valueOrNull;
          if (!NotificationRouteResolver.isIntendedForUser(
            notificationUserId: pending.userId,
            sessionUserId: session?.userId,
          )) {
            return HomePage.routePath;
          }
          return NotificationRouteResolver.resolve(
            type: pending.type,
            role: RfiUserRoleResolver.fromSession(session),
            referenceType: pending.referenceType,
            referenceId: pending.referenceId,
          );
        }
      }
      if (loggedIn && loc == LoginPage.routePath) {
        return HomePage.routePath;
      }
      return null;
    },
    routes: <RouteBase>[
      GoRoute(
        path: SplashPage.routePath,
        name: SplashPage.routeName,
        pageBuilder: (BuildContext context, GoRouterState state) {
          // No fade-in: native launch screen hands off to the same brand color.
          return NoTransitionPage<void>(
            key: state.pageKey,
            child: const AppSystemBackScope(child: SplashPage()),
          );
        },
      ),
      GoRoute(
        path: LoginPage.routePath,
        name: LoginPage.routeName,
        pageBuilder: (BuildContext context, GoRouterState state) {
          return fadeSlidePage(key: state.pageKey, child: const LoginPage());
        },
      ),
      GoRoute(
        path: ForgotPasswordPage.routePath,
        name: ForgotPasswordPage.routeName,
        pageBuilder: (BuildContext context, GoRouterState state) {
          return fadeSlidePage(
            key: state.pageKey,
            child: const ForgotPasswordPage(),
          );
        },
      ),
      StatefulShellRoute.indexedStack(
        builder:
            (
              BuildContext context,
              GoRouterState state,
              StatefulNavigationShell navigationShell,
            ) {
              return AppUpdateHost(
                child: AppShell(navigationShell: navigationShell),
              );
            },
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: HomePage.routePath,
                name: HomePage.routeName,
                builder: (BuildContext context, GoRouterState state) {
                  return const HomePage();
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: WorksPage.routePath,
                name: WorksPage.routeName,
                builder: (BuildContext context, GoRouterState state) {
                  return const WorksPage();
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: UpdateFormsPage.routePath,
                name: UpdateFormsPage.routeName,
                builder: (BuildContext context, GoRouterState state) {
                  return const UpdateFormsPage();
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: ModuleCatalog.rfi.routePath,
                name: ModuleCatalog.rfi.routeName,
                builder: (BuildContext context, GoRouterState state) {
                  return const RfiPage();
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: MorePage.routePath,
                name: MorePage.routeName,
                builder: (BuildContext context, GoRouterState state) {
                  return const MorePage();
                },
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: ReportsPage.routePath,
        name: ReportsPage.routeName,
        pageBuilder: (BuildContext context, GoRouterState state) {
          return fadeSlidePage(
            key: state.pageKey,
            child: Scaffold(
              appBar: AppBar(title: const Text('Reports')),
              body: const ReportsPage(),
            ),
          );
        },
      ),
      GoRoute(
        path: ActivitiesExportPage.routePath,
        name: ActivitiesExportPage.routeName,
        pageBuilder: (BuildContext context, GoRouterState state) {
          final String name = state.uri.queryParameters['name'] ?? '';
          return fadeSlidePage(
            key: state.pageKey,
            child: ActivitiesExportPage(
              title: name.isEmpty ? 'Activities Export Report' : name,
            ),
          );
        },
      ),
      GoRoute(
        path: ContractDetailReportPage.routePath,
        name: ContractDetailReportPage.routeName,
        pageBuilder: (BuildContext context, GoRouterState state) {
          final String name = state.uri.queryParameters['name'] ?? '';
          return fadeSlidePage(
            key: state.pageKey,
            child: ContractDetailReportPage(
              title: name.isEmpty ? 'Contract Detail Report' : name,
            ),
          );
        },
      ),
      GoRoute(
        path: ListOfContractsReportPage.routePath,
        name: ListOfContractsReportPage.routeName,
        pageBuilder: (BuildContext context, GoRouterState state) {
          final String name = state.uri.queryParameters['name'] ?? '';
          return fadeSlidePage(
            key: state.pageKey,
            child: ListOfContractsReportPage(
              title: name.isEmpty ? 'List of Contracts Report' : name,
            ),
          );
        },
      ),
      GoRoute(
        path: BgInsuranceReportPage.routePath,
        name: BgInsuranceReportPage.routeName,
        pageBuilder: (BuildContext context, GoRouterState state) {
          final String name = state.uri.queryParameters['name'] ?? '';
          return fadeSlidePage(
            key: state.pageKey,
            child: BgInsuranceReportPage(
              title: name.isEmpty ? 'BG/Insurance Report' : name,
            ),
          );
        },
      ),
      GoRoute(
        path: ContractCompletionReportPage.routePath,
        name: ContractCompletionReportPage.routeName,
        pageBuilder: (BuildContext context, GoRouterState state) {
          final String name = state.uri.queryParameters['name'] ?? '';
          return fadeSlidePage(
            key: state.pageKey,
            child: ContractCompletionReportPage(
              title: name.isEmpty ? 'Contract Completion Report' : name,
            ),
          );
        },
      ),
      GoRoute(
        path: BgContractualLettersPage.routePath,
        name: BgContractualLettersPage.routeName,
        pageBuilder: (BuildContext context, GoRouterState state) {
          final String name = state.uri.queryParameters['name'] ?? '';
          return fadeSlidePage(
            key: state.pageKey,
            child: BgContractualLettersPage(
              title: name.isEmpty
                  ? 'List of Contracts Closer to BG Expiry Date'
                  : name,
            ),
          );
        },
      ),
      GoRoute(
        path: InsuranceContractualLettersPage.routePath,
        name: InsuranceContractualLettersPage.routeName,
        pageBuilder: (BuildContext context, GoRouterState state) {
          final String name = state.uri.queryParameters['name'] ?? '';
          return fadeSlidePage(
            key: state.pageKey,
            child: InsuranceContractualLettersPage(
              title: name.isEmpty
                  ? 'List of Contracts Closer to Insurance Expiry Date'
                  : name,
            ),
          );
        },
      ),
      GoRoute(
        path: DocContractualLettersPage.routePath,
        name: DocContractualLettersPage.routeName,
        pageBuilder: (BuildContext context, GoRouterState state) {
          final String name = state.uri.queryParameters['name'] ?? '';
          return fadeSlidePage(
            key: state.pageKey,
            child: DocContractualLettersPage(
              title: name.isEmpty
                  ? 'List of Contracts Closer to DOC Expiry Date'
                  : name,
            ),
          );
        },
      ),
      GoRoute(
        path: QualityControlSummaryReportPage.routePath,
        name: QualityControlSummaryReportPage.routeName,
        pageBuilder: (BuildContext context, GoRouterState state) {
          final String name = state.uri.queryParameters['name'] ?? '';
          return fadeSlidePage(
            key: state.pageKey,
            child: QualityControlSummaryReportPage(
              title: name.isEmpty
                  ? 'Quality Control Summary Tests Report'
                  : name,
            ),
          );
        },
      ),
      GoRoute(
        path: RfiSummaryReportPage.routePath,
        name: RfiSummaryReportPage.routeName,
        pageBuilder: (BuildContext context, GoRouterState state) {
          final String name = state.uri.queryParameters['name'] ?? '';
          return fadeSlidePage(
            key: state.pageKey,
            child: RfiSummaryReportPage(
              title: name.isEmpty ? 'RFI Summary Report' : name,
            ),
          );
        },
      ),
      GoRoute(
        path: PendingIssuesReportPage.routePath,
        name: PendingIssuesReportPage.routeName,
        pageBuilder: (BuildContext context, GoRouterState state) {
          final String name = state.uri.queryParameters['name'] ?? '';
          return fadeSlidePage(
            key: state.pageKey,
            child: PendingIssuesReportPage(
              title: name.isEmpty ? 'Pending Issues Report' : name,
            ),
          );
        },
      ),
      GoRoute(
        path: IssueDetailsReportPage.routePath,
        name: IssueDetailsReportPage.routeName,
        pageBuilder: (BuildContext context, GoRouterState state) {
          final String name = state.uri.queryParameters['name'] ?? '';
          return fadeSlidePage(
            key: state.pageKey,
            child: IssueDetailsReportPage(
              title: name.isEmpty ? 'Issues Details Report' : name,
            ),
          );
        },
      ),
      GoRoute(
        path: LandAcquisitionReportPage.routePath,
        name: LandAcquisitionReportPage.routeName,
        pageBuilder: (BuildContext context, GoRouterState state) {
          final String name = state.uri.queryParameters['name'] ?? '';
          return fadeSlidePage(
            key: state.pageKey,
            child: LandAcquisitionReportPage(
              title: name.isEmpty ? 'Land Acquisition Report' : name,
            ),
          );
        },
      ),
      GoRoute(
        path: UtilityShiftingReportPage.routePath,
        name: UtilityShiftingReportPage.routeName,
        pageBuilder: (BuildContext context, GoRouterState state) {
          final String name = state.uri.queryParameters['name'] ?? '';
          return fadeSlidePage(
            key: state.pageKey,
            child: UtilityShiftingReportPage(
              title: name.isEmpty ? 'Utility Shifting Report' : name,
            ),
          );
        },
      ),
      GoRoute(
        path: ReportPlaceholderPage.routePath,
        name: ReportPlaceholderPage.routeName,
        pageBuilder: (BuildContext context, GoRouterState state) {
          final String formId = state.pathParameters['formId'] ?? '';
          final String name = state.uri.queryParameters['name'] ?? '';
          final String url = state.uri.queryParameters['url'] ?? '';
          return fadeSlidePage(
            key: state.pageKey,
            child: ReportPlaceholderPage(
              formId: formId,
              formName: name,
              webFormUrl: url,
            ),
          );
        },
      ),
      GoRoute(
        path: ProjectOverviewPage.routePath,
        name: ProjectOverviewPage.routeName,
        pageBuilder: (BuildContext context, GoRouterState state) {
          final String projectId = state.pathParameters['projectId'] ?? '';
          final String name = state.uri.queryParameters['name'] ?? '';
          return fadeSlidePage(
            key: state.pageKey,
            child: ProjectOverviewPage(
              projectId: projectId,
              fallbackName: name,
            ),
          );
        },
      ),
      GoRoute(
        path: SiteImagesPage.routePath,
        name: SiteImagesPage.routeName,
        pageBuilder: (BuildContext context, GoRouterState state) {
          final String projectId = state.pathParameters['projectId'] ?? '';
          final String name = state.uri.queryParameters['name'] ?? '';
          return fadeSlidePage(
            key: state.pageKey,
            child: SiteImagesPage(projectId: projectId, fallbackName: name),
          );
        },
      ),
      GoRoute(
        path: DailyProgressPage.routePath,
        name: DailyProgressPage.routeName,
        pageBuilder: (BuildContext context, GoRouterState state) {
          final String projectId = state.pathParameters['projectId'] ?? '';
          final String name = state.uri.queryParameters['name'] ?? '';
          return fadeSlidePage(
            key: state.pageKey,
            child: DailyProgressPage(projectId: projectId, fallbackName: name),
          );
        },
      ),
      GoRoute(
        path: ExceptionReportPage.routePath,
        name: ExceptionReportPage.routeName,
        pageBuilder: (BuildContext context, GoRouterState state) {
          final String projectId = state.pathParameters['projectId'] ?? '';
          final String name = state.uri.queryParameters['name'] ?? '';
          return fadeSlidePage(
            key: state.pageKey,
            child: ExceptionReportPage(
              projectId: projectId,
              fallbackName: name,
            ),
          );
        },
      ),
      GoRoute(
        path: ExceptionReportDetailPage.routePath,
        name: ExceptionReportDetailPage.routeName,
        pageBuilder: (BuildContext context, GoRouterState state) {
          final String projectId = state.pathParameters['projectId'] ?? '';
          final String structureIdRaw =
              state.pathParameters['structureId'] ?? '';
          final int structureId = int.tryParse(structureIdRaw) ?? 0;
          final String name = state.uri.queryParameters['name'] ?? '';
          return fadeSlidePage(
            key: state.pageKey,
            child: ExceptionReportDetailPage(
              projectId: projectId,
              structureId: structureId,
              fallbackName: name,
            ),
          );
        },
      ),
      GoRoute(
        path: ExecutionProgressPage.routePath,
        name: ExecutionProgressPage.routeName,
        redirect: (BuildContext context, GoRouterState state) {
          // Progress chart lives on Project Overview; keep deep link working.
          final String projectId = state.pathParameters['projectId'] ?? '';
          final String name = state.uri.queryParameters['name'] ?? '';
          final Uri overview = Uri(
            path: '/works/overview/${Uri.encodeComponent(projectId)}',
            queryParameters: name.trim().isEmpty
                ? null
                : <String, String>{'name': name},
          );
          return overview.toString();
        },
      ),
      GoRoute(
        path: RfiSectionPage.routePath,
        name: RfiSectionPage.routeName,
        pageBuilder: (BuildContext context, GoRouterState state) {
          return fadeSlidePage(
            key: state.pageKey,
            child: RfiSectionPage(
              section: state.pathParameters['section'] ?? '',
            ),
          );
        },
      ),
      GoRoute(
        path: RfiInspectionFlowPage.routePath,
        name: RfiInspectionFlowPage.routeName,
        pageBuilder: (BuildContext context, GoRouterState state) {
          final Object? extra = state.extra;
          final RfiInspectionFlowArgs args = extra is RfiInspectionFlowArgs
              ? extra
              : RfiInspectionFlowArgs(
                  rfiId:
                      int.tryParse(state.uri.queryParameters['rfiId'] ?? '') ??
                      0,
                  rfiCategory: state.uri.queryParameters['category'] ?? '',
                  offline: state.uri.queryParameters['offline'] == '1',
                  viewOnly: state.uri.queryParameters['viewOnly'] == '1',
                );
          return fadeSlidePage(
            key: state.pageKey,
            child: RfiInspectionFlowPage(args: args),
          );
        },
      ),
      GoRoute(
        path: ProfilePage.routePath,
        name: ProfilePage.routeName,
        pageBuilder: (BuildContext context, GoRouterState state) {
          return fadeSlidePage(key: state.pageKey, child: const ProfilePage());
        },
      ),
      GoRoute(
        path: OfflineSyncPage.routePath,
        name: OfflineSyncPage.routeName,
        pageBuilder: (BuildContext context, GoRouterState state) {
          return fadeSlidePage(
            key: state.pageKey,
            child: const OfflineSyncPage(),
          );
        },
      ),
      GoRoute(
        path: SettingsPage.routePath,
        name: SettingsPage.routeName,
        pageBuilder: (BuildContext context, GoRouterState state) {
          return fadeSlidePage(key: state.pageKey, child: const SettingsPage());
        },
      ),
      GoRoute(
        path: PrivacyPolicyPage.routePath,
        name: PrivacyPolicyPage.routeName,
        pageBuilder: (BuildContext context, GoRouterState state) {
          return fadeSlidePage(
            key: state.pageKey,
            child: const PrivacyPolicyPage(),
          );
        },
      ),
      GoRoute(
        path: AddProjectFormPage.routePath,
        name: AddProjectFormPage.routeName,
        pageBuilder: (BuildContext context, GoRouterState state) {
          return fadeSlidePage(
            key: state.pageKey,
            child: AddProjectFormPage(
              projectId: state.uri.queryParameters['projectId'] ?? '',
              prefill: AddProjectFormPage.prefillFromExtra(state.extra),
            ),
          );
        },
      ),
      GoRoute(
        path: AddContractFormPage.routePath,
        name: AddContractFormPage.routeName,
        pageBuilder: (BuildContext context, GoRouterState state) {
          return fadeSlidePage(
            key: state.pageKey,
            child: const AddContractFormPage(),
          );
        },
      ),
      GoRoute(
        path: AddContractorFormPage.routePath,
        name: AddContractorFormPage.routeName,
        pageBuilder: (BuildContext context, GoRouterState state) {
          return fadeSlidePage(
            key: state.pageKey,
            child: AddContractorFormPage(
              contractorId: state.uri.queryParameters['contractorId'] ?? '',
              prefill: AddContractorFormPage.prefillFromExtra(state.extra),
            ),
          );
        },
      ),
      GoRoute(
        path: AddContractorFormPage.editRoutePath,
        name: AddContractorFormPage.editRouteName,
        pageBuilder: (BuildContext context, GoRouterState state) {
          return fadeSlidePage(
            key: state.pageKey,
            child: AddContractorFormPage(
              contractorId: state.pathParameters['contractorId'] ?? '',
              prefill: AddContractorFormPage.prefillFromExtra(state.extra),
            ),
          );
        },
      ),
      GoRoute(
        path: AddDesignFormPage.routePath,
        name: AddDesignFormPage.routeName,
        pageBuilder: (BuildContext context, GoRouterState state) {
          return fadeSlidePage(
            key: state.pageKey,
            child: AddDesignFormPage(
              designId: state.uri.queryParameters['designId'] ?? '',
              prefill: AddDesignFormPage.prefillFromExtra(state.extra),
            ),
          );
        },
      ),
      GoRoute(
        path: AddUtilityShiftingFormPage.routePath,
        name: AddUtilityShiftingFormPage.routeName,
        pageBuilder: (BuildContext context, GoRouterState state) {
          return fadeSlidePage(
            key: state.pageKey,
            child: AddUtilityShiftingFormPage(
              utilityShiftingId:
                  state.uri.queryParameters['utilityShiftingId'] ?? '',
            ),
          );
        },
      ),
      GoRoute(
        path: AddUtilityShiftingFormPage.editRoutePath,
        name: AddUtilityShiftingFormPage.editRouteName,
        pageBuilder: (BuildContext context, GoRouterState state) {
          return fadeSlidePage(
            key: state.pageKey,
            child: AddUtilityShiftingFormPage(
              utilityShiftingId:
                  state.pathParameters['utilityShiftingId'] ?? '',
            ),
          );
        },
      ),
      GoRoute(
        path: AddStructureFormPage.routePath,
        name: AddStructureFormPage.routeName,
        pageBuilder: (BuildContext context, GoRouterState state) {
          return fadeSlidePage(
            key: state.pageKey,
            child: AddStructureFormPage(
              projectId: state.uri.queryParameters['projectId'] ?? '',
            ),
          );
        },
      ),
      GoRoute(
        path: AddStructureFormPage.editRoutePath,
        name: AddStructureFormPage.editRouteName,
        pageBuilder: (BuildContext context, GoRouterState state) {
          return fadeSlidePage(
            key: state.pageKey,
            child: AddStructureFormPage(
              projectId: state.pathParameters['projectId'] ?? '',
            ),
          );
        },
      ),
      GoRoute(
        path: UpdateStructureFormPage.routePath,
        name: UpdateStructureFormPage.routeName,
        pageBuilder: (BuildContext context, GoRouterState state) {
          return fadeSlidePage(
            key: state.pageKey,
            child: UpdateStructureFormPage(
              structureId: state.pathParameters['structureId'] ?? '',
            ),
          );
        },
      ),
      GoRoute(
        path: RdsoDrawingDetailPage.routePath,
        name: RdsoDrawingDetailPage.routeName,
        pageBuilder: (BuildContext context, GoRouterState state) {
          final Object? extra = state.extra;
          final String drawingId = state.pathParameters['drawingId'] ?? '';
          final RdsoDrawingRow drawing = extra is RdsoDrawingRow
              ? extra
              : RdsoDrawingRow(
                  id: drawingId,
                  subheadId: '',
                  subheadName: '',
                  drawingKey: drawingId,
                  name: '',
                  description: '',
                  sourceUrl: '',
                  fileSize: null,
                  fileId: null,
                  status: '',
                  department: '',
                  revision: '',
                  revisionDate: '',
                );
          return fadeSlidePage(
            key: state.pageKey,
            child: RdsoDrawingDetailPage(drawing: drawing),
          );
        },
      ),
      GoRoute(
        path: MailModulePage.routePath,
        name: MailModulePage.routeName,
        redirect: (BuildContext context, GoRouterState state) {
          if (state.uri.path == MailModulePage.routePath) {
            return MailModulePage.folderPath(MailFolder.dashboard);
          }
          return null;
        },
        routes: <RouteBase>[
          GoRoute(
            path: 'dashboard',
            name: 'mail-dashboard',
            pageBuilder: (BuildContext context, GoRouterState state) {
              return fadeSlidePage(
                key: state.pageKey,
                child: const MailModulePage(folder: MailFolder.dashboard),
              );
            },
          ),
          GoRoute(
            path: 'inbox',
            name: 'mail-inbox',
            pageBuilder: (BuildContext context, GoRouterState state) {
              return fadeSlidePage(
                key: state.pageKey,
                child: const MailModulePage(folder: MailFolder.inbox),
              );
            },
          ),
          GoRoute(
            path: 'sent',
            name: 'mail-sent',
            pageBuilder: (BuildContext context, GoRouterState state) {
              return fadeSlidePage(
                key: state.pageKey,
                child: const MailModulePage(folder: MailFolder.sent),
              );
            },
          ),
          GoRoute(
            path: 'drafts',
            name: 'mail-drafts',
            pageBuilder: (BuildContext context, GoRouterState state) {
              return fadeSlidePage(
                key: state.pageKey,
                child: const MailModulePage(folder: MailFolder.drafts),
              );
            },
          ),
          GoRoute(
            path: 'trash',
            name: 'mail-trash',
            pageBuilder: (BuildContext context, GoRouterState state) {
              return fadeSlidePage(
                key: state.pageKey,
                child: const MailModulePage(folder: MailFolder.trash),
              );
            },
          ),
          GoRoute(
            path: 'starred',
            name: 'mail-starred',
            pageBuilder: (BuildContext context, GoRouterState state) {
              return fadeSlidePage(
                key: state.pageKey,
                child: const MailModulePage(folder: MailFolder.starred),
              );
            },
          ),
          GoRoute(
            path: 'important',
            name: 'mail-important',
            pageBuilder: (BuildContext context, GoRouterState state) {
              return fadeSlidePage(
                key: state.pageKey,
                child: const MailModulePage(folder: MailFolder.important),
              );
            },
          ),
          GoRoute(
            path: 'repository',
            name: MailRepositoryPage.routeName,
            pageBuilder: (BuildContext context, GoRouterState state) {
              return fadeSlidePage(
                key: state.pageKey,
                child: const MailModulePage(folder: MailFolder.repository),
              );
            },
          ),
          GoRoute(
            path: 'compose',
            name: MailComposePage.routeName,
            pageBuilder: (BuildContext context, GoRouterState state) {
              final String? draftId = state.uri.queryParameters['draftId'];
              final MailComposeInitialData? initialData =
                  state.extra is MailComposeInitialData
                  ? state.extra! as MailComposeInitialData
                  : null;
              return fadeSlidePage(
                key: state.pageKey,
                child: MailComposePage(
                  draftId: int.tryParse(draftId ?? ''),
                  initialData: initialData,
                ),
              );
            },
          ),
          GoRoute(
            path: 'label/:name',
            name: 'mail-label',
            pageBuilder: (BuildContext context, GoRouterState state) {
              final String name = state.pathParameters['name'] ?? '';
              return fadeSlidePage(
                key: state.pageKey,
                child: MailModulePage(
                  folder: MailFolder.label,
                  labelName: Uri.decodeComponent(name),
                ),
              );
            },
          ),
        ],
      ),
      GoRoute(
        path: '/module/quality',
        name: 'forms-quality-group',
        pageBuilder: (BuildContext context, GoRouterState state) {
          final AppModule quality = ModuleCatalog.moduleById('quality')!;
          return fadeSlidePage(
            key: state.pageKey,
            child: ModuleGridPage(
              title: quality.title,
              modules: quality.children,
            ),
          );
        },
      ),
      ...ModuleCatalog.routable
          .where((AppModule module) => module.id != 'mail')
          .map((AppModule module) {
            return GoRoute(
              path: module.routePath,
              name: module.routeName,
              pageBuilder: (BuildContext context, GoRouterState state) {
                final Widget page = module.routeName == IssuesPage.routeName
                    ? const IssuesPage()
                    : module.routeName == DesignDrawingPage.routeName
                    ? const DesignDrawingPage()
                    : module.routeName == UtilityShiftingPage.routeName
                    ? const UtilityShiftingPage()
                    : module.routeName == P6UpdatesPage.routeName
                    ? const P6UpdatesPage()
                    : module.routeName == ProjectsPage.routeName
                    ? const ProjectsPage()
                    : module.routeName == StructuresPage.routeName
                    ? const StructuresPage()
                    : module.routeName == StructureFormPage.routeName
                    ? const StructureFormPage()
                    : module.routeName == ContractsPage.routeName
                    ? const ContractsPage()
                    : module.routeName == ContractorsPage.routeName
                    ? const ContractorsPage()
                    : module.routeName == MaterialReceiptsPage.routeName
                    ? const MaterialReceiptsPage()
                    : module.routeName == QualityTestRegisterPage.routeName
                    ? const QualityTestRegisterPage()
                    : module.routeName == ActivityRegisterPage.routeName
                    ? const ActivityRegisterPage()
                    : module.routeName == NcrObservationsPage.routeName
                    ? const NcrObservationsPage()
                    : module.routeName == RdsoRevisionMonitorPage.routeName
                    ? const RdsoRevisionMonitorPage()
                    : module.routeName == RdsoLibraryPage.routeName
                    ? const RdsoLibraryPage()
                    : module.routeName == CodesManualsPage.routeName
                    ? const CodesManualsPage()
                    : module.routeName == 'reports-activities'
                    ? const ActivitiesExportPage(
                        title: 'Contract-wise Activities',
                      )
                    : ModulePlaceholderPage(module: module);
                return fadeSlidePage(key: state.pageKey, child: page);
              },
              routes: module.routeName == IssuesPage.routeName
                  ? <RouteBase>[
                      GoRoute(
                        path: 'add',
                        name: AddIssueFormPage.routeName,
                        pageBuilder:
                            (BuildContext context, GoRouterState state) {
                              return fadeSlidePage(
                                key: state.pageKey,
                                child: AddIssueFormPage(
                                  issueId:
                                      state.uri.queryParameters['issueId'] ??
                                      '',
                                  fromNotification:
                                      state.uri.queryParameters['notify'] ==
                                      '1',
                                ),
                              );
                            },
                      ),
                    ]
                  : module.routeName == MaterialReceiptsPage.routeName
                  ? <RouteBase>[
                      GoRoute(
                        path: 'add',
                        name: MaterialReceiptFormPage.routeNameAdd,
                        pageBuilder:
                            (BuildContext context, GoRouterState state) {
                              return fadeSlidePage(
                                key: state.pageKey,
                                child: const MaterialReceiptFormPage(),
                              );
                            },
                      ),
                      GoRoute(
                        path: 'receipt/:receiptId',
                        name: MaterialReceiptFormPage.routeNameEdit,
                        pageBuilder:
                            (BuildContext context, GoRouterState state) {
                              final String receiptId =
                                  state.pathParameters['receiptId'] ?? '';
                              return fadeSlidePage(
                                key: state.pageKey,
                                child: MaterialReceiptFormPage(
                                  receiptId: Uri.decodeComponent(receiptId),
                                ),
                              );
                            },
                      ),
                    ]
                  : module.routeName == QualityTestRegisterPage.routeName
                  ? <RouteBase>[
                      GoRoute(
                        path: 'obligation/:obligationId',
                        name: QualityTestRegisterDetailPage.routeName,
                        pageBuilder:
                            (BuildContext context, GoRouterState state) {
                              final int obligationId =
                                  int.tryParse(
                                    state.pathParameters['obligationId'] ?? '',
                                  ) ??
                                  0;
                              return fadeSlidePage(
                                key: state.pageKey,
                                child: QualityTestRegisterDetailPage(
                                  obligationId: obligationId,
                                ),
                              );
                            },
                        routes: <RouteBase>[
                          GoRoute(
                            path: 'traceability',
                            name: QualityTestRegisterTraceabilityPage.routeName,
                            pageBuilder:
                                (BuildContext context, GoRouterState state) {
                                  final int obligationId =
                                      int.tryParse(
                                        state.pathParameters['obligationId'] ??
                                            '',
                                      ) ??
                                      0;
                                  return fadeSlidePage(
                                    key: state.pageKey,
                                    child: QualityTestRegisterTraceabilityPage(
                                      obligationId: obligationId,
                                    ),
                                  );
                                },
                          ),
                        ],
                      ),
                    ]
                  : module.routeName == ActivityRegisterPage.routeName
                  ? <RouteBase>[
                      GoRoute(
                        path: 'activity/:activityId',
                        name: ActivityRegisterViewPage.routeName,
                        pageBuilder:
                            (BuildContext context, GoRouterState state) {
                              final int activityId =
                                  int.tryParse(
                                    state.pathParameters['activityId'] ?? '',
                                  ) ??
                                  0;
                              return fadeSlidePage(
                                key: state.pageKey,
                                child: ActivityRegisterViewPage(
                                  activityId: activityId,
                                ),
                              );
                            },
                        routes: <RouteBase>[
                          GoRoute(
                            path: 'revisions',
                            name: ActivityRegisterRevisionsPage.routeName,
                            pageBuilder:
                                (BuildContext context, GoRouterState state) {
                                  final int activityId =
                                      int.tryParse(
                                        state.pathParameters['activityId'] ??
                                            '',
                                      ) ??
                                      0;
                                  return fadeSlidePage(
                                    key: state.pageKey,
                                    child: ActivityRegisterRevisionsPage(
                                      activityId: activityId,
                                    ),
                                  );
                                },
                          ),
                          GoRoute(
                            path: 'edit',
                            name: ActivityRegisterEditPage.routeName,
                            pageBuilder:
                                (BuildContext context, GoRouterState state) {
                                  final int activityId =
                                      int.tryParse(
                                        state.pathParameters['activityId'] ??
                                            '',
                                      ) ??
                                      0;
                                  final Object? extra = state.extra;
                                  return fadeSlidePage(
                                    key: state.pageKey,
                                    child: ActivityRegisterEditPage(
                                      activityId: activityId,
                                      initial: extra is ActivityRow
                                          ? extra
                                          : null,
                                    ),
                                  );
                                },
                          ),
                          GoRoute(
                            path: 'clear-actuals',
                            name: ActivityRegisterClearActualsPage.routeName,
                            pageBuilder:
                                (BuildContext context, GoRouterState state) {
                                  final int activityId =
                                      int.tryParse(
                                        state.pathParameters['activityId'] ??
                                            '',
                                      ) ??
                                      0;
                                  return fadeSlidePage(
                                    key: state.pageKey,
                                    child: ActivityRegisterClearActualsPage(
                                      activityId: activityId,
                                    ),
                                  );
                                },
                          ),
                        ],
                      ),
                    ]
                  : module.routeName == NcrObservationsPage.routeName
                  ? <RouteBase>[
                      GoRoute(
                        path: 'item/:observationId',
                        name: NcrObservationDetailPage.routeName,
                        pageBuilder:
                            (BuildContext context, GoRouterState state) {
                              final int observationId =
                                  int.tryParse(
                                    state.pathParameters['observationId'] ?? '',
                                  ) ??
                                  0;
                              return fadeSlidePage(
                                key: state.pageKey,
                                child: NcrObservationDetailPage(
                                  observationId: observationId,
                                ),
                              );
                            },
                      ),
                    ]
                  : const <RouteBase>[],
            );
          }),
    ],
  );
});
