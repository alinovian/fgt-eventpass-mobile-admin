import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

// ==============================================================================
// Core Services & Connectivity
// ==============================================================================
import 'core/services/connectivity_service.dart';
import 'core/connectivity/presentation/bloc/connectivity_bloc.dart';
import 'core/connectivity/presentation/bloc/connectivity_event.dart';

// ==============================================================================
// Auth Feature - Data, Domain, Presentation
// ==============================================================================
import 'core/theme/app_theme.dart';
import 'core/navigation/main_navigation_wrapper.dart';
import 'features/auth/data/data_source/auth_local_data_source.dart';
import 'features/auth/data/data_source/auth_remote_data_source.dart';
import 'features/auth/data/repositories/auth_repository_impl.dart';
import 'features/auth/domain/usecase/check_auth_status.dart';
import 'features/auth/domain/usecase/get_cached_user.dart';
import 'features/auth/domain/usecase/login_user.dart';
import 'features/auth/domain/usecase/logout_user.dart';
import 'features/auth/domain/usecase/register_user.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/auth/presentation/bloc/auth_event.dart';
import 'features/auth/presentation/bloc/auth_state.dart';
import 'features/auth/presentation/pages/login_page.dart';

// ==============================================================================
// Event Feature - Data, Domain, Presentation
// ==============================================================================
import 'features/event/data/data_source/event_remote_data_source.dart';
import 'features/event/data/repositories/event_repository_impl.dart';
import 'features/event/domain/usecase/get_events.dart';
import 'features/event/domain/usecase/get_event_by_id.dart';

import 'features/event/domain/usecase/create_event.dart';
import 'features/event/domain/usecase/update_event.dart';
import 'features/event/domain/usecase/delete_event.dart';
import 'features/event/presentation/bloc/event_bloc.dart';
import 'features/event/presentation/bloc/event_event.dart';

// ==============================================================================
// Guest Feature - Data, Domain, Presentation
// ==============================================================================
import 'features/guest/data/data_source/guest_remote_data_source.dart';
import 'features/guest/data/repositories/guest_repository_impl.dart';
import 'features/guest/domain/usecase/get_guests.dart';
import 'features/guest/domain/usecase/get_guests_by_user_id.dart';
import 'features/guest/domain/usecase/get_event_participants.dart';
import 'features/guest/domain/usecase/get_guest_by_id.dart';
import 'features/guest/domain/usecase/create_guest.dart';
import 'features/guest/domain/usecase/create_guest_with_face.dart';
import 'features/guest/domain/usecase/create_event_guest.dart';
import 'features/guest/domain/usecase/update_guest.dart';
import 'features/guest/domain/usecase/delete_guest.dart';
import 'features/guest/domain/usecase/generate_qr_codes.dart';
import 'features/guest/presentation/bloc/guest_bloc.dart';
import 'core/services/qr_code_service.dart';

// ==============================================================================
// Report Feature - Data, Domain, Presentation
// ==============================================================================
import 'features/report/data/data_source/report_remote_data_source.dart';
import 'features/report/data/data_source/report_local_data_source.dart';
import 'features/report/data/repositories/report_repository_impl.dart';
import 'features/report/domain/usecase/get_reports.dart';
import 'features/report/domain/usecase/get_report_detail.dart';
import 'features/report/presentation/bloc/report_bloc.dart';
import 'features/report/presentation/bloc/report_event.dart';

// Guest services
import 'core/services/face_recognition_service.dart';

// ==============================================================================
// Category Feature - Data, Domain, Presentation
// ==============================================================================
import 'features/category/data/data_source/category_remote_data_source.dart';
import 'features/category/data/repositories/category_repository_impl.dart';
import 'features/category/domain/usecase/get_categories.dart';
import 'features/category/presentation/bloc/category_bloc.dart';

// ==============================================================================
// Checkin Feature - Data, Domain, Presentation
// ==============================================================================
import 'features/checkin/data/data_source/checkin_remote_data_source.dart';
import 'features/checkin/data/data_source/attendance_firebase_data_source.dart';
import 'features/checkin/data/repositories/checkin_repository_impl.dart';
import 'features/checkin/domain/usecase/scan_qr_code.dart';
import 'features/checkin/domain/usecase/manual_checkin.dart';
import 'features/checkin/domain/usecase/face_recognition_checkin.dart';
import 'features/checkin/domain/usecase/search_participants.dart';
import 'features/checkin/domain/usecase/get_attendance_stream.dart';
import 'features/checkin/presentation/bloc/checkin_bloc.dart';
import 'features/checkin/presentation/bloc/attendance_stats_bloc.dart';

// ==============================================================================
// Account Feature - Data, Domain, Presentation
// ==============================================================================
import 'features/account/data/data_source/account_remote_data_source.dart';
import 'features/account/data/repositories/account_repository_impl.dart';
import 'features/account/domain/usecase/get_user_profile.dart';
import 'features/account/domain/usecase/update_user_profile.dart';
import 'features/account/domain/usecase/change_password.dart';
import 'features/account/presentation/bloc/account_bloc.dart';

// ==============================================================================
// Local Data Sources
// ==============================================================================
import 'core/database/database_helper.dart';
import 'features/event/data/data_source/event_local_data_source.dart';
import 'features/guest/data/data_source/guest_local_data_source.dart';
import 'features/checkin/data/data_source/checkin_local_data_source.dart';

// ==============================================================================
// Repository Interfaces
// ==============================================================================
import 'features/event/domain/repositories/event_repository.dart';
import 'features/guest/domain/repositories/guest_repository.dart';
import 'features/checkin/domain/repositories/checkin_repository.dart';

// ==============================================================================
// Sync Feature - Background Data Synchronization
// ==============================================================================
import 'core/sync/presentation/bloc/sync_bloc.dart';
import 'core/sync/presentation/bloc/sync_event.dart';

/// Application entry point
/// Initializes dependencies and starts the Flutter app
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Configure system UI overlay (status bar)
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
    ),
  );

  // ============================================================================
  // External Dependencies Initialization
  // ============================================================================
  final sharedPreferences = await SharedPreferences.getInstance();
  final httpClient = http.Client();
  final connectivityService = ConnectivityServiceImpl();
  final databaseHelper = DatabaseHelper.instance;

  // Debug: Print database contents for inspection
  debugPrintTable();

  // ============================================================================
  // Auth Data Layer Initialization
  // ============================================================================
  final authRemoteDataSource = AuthRemoteDataSourceImpl(client: httpClient);
  final authLocalDataSource = AuthLocalDataSourceImpl(
    sharedPreferences: sharedPreferences,
  );

  // Auth repository implementation
  final authRepository = AuthRepositoryImpl(
    remoteDataSource: authRemoteDataSource,
    localDataSource: authLocalDataSource,
  );

  // ============================================================================
  // Event Data Layer Initialization (partial - will be completed after Firebase)
  // ============================================================================
  final eventRemoteDataSource = EventRemoteDataSourceImpl(
    client: httpClient,
    sharedPreferences: sharedPreferences,
  );
  final eventLocalDataSource = EventLocalDataSourceImpl(
    databaseHelper: databaseHelper,
  );

  // ============================================================================
  // Guest Data Layer Initialization
  // ============================================================================
  final guestRemoteDataSource = GuestRemoteDataSourceImpl(
    client: httpClient,
    sharedPreferences: sharedPreferences,
  );
  final guestLocalDataSource = GuestLocalDataSourceImpl(
    databaseHelper: databaseHelper,
  );

  // Face Recognition Service
  final faceRecognitionService = FaceRecognitionService();

  // ============================================================================
  // Category Data Layer Initialization
  // ============================================================================
  final categoryRemoteDataSource = CategoryRemoteDataSourceImpl(
    client: httpClient,
    sharedPreferences: sharedPreferences,
  );
  final categoryRepository = CategoryRepositoryImpl(
    remoteDataSource: categoryRemoteDataSource,
  );

  // ============================================================================
  // Checkin Data Layer Initialization
  // ============================================================================
  final checkinRemoteDataSource = CheckinRemoteDataSourceImpl(
    client: httpClient,
  );
  final checkinLocalDataSource = CheckinLocalDataSource(
    databaseHelper: databaseHelper,
  );

  final attendanceFirebaseDataSource = AttendanceFirebaseDataSource();

  // Create EventRepository after AttendanceFirebaseDataSource is initialized
  final eventRepository = EventRepositoryImpl(
    remoteDataSource: eventRemoteDataSource,
    localDataSource: eventLocalDataSource,
    connectivityService: connectivityService,
    attendanceFirebaseDataSource: attendanceFirebaseDataSource,
  );

  final checkinRepository = CheckinRepositoryImpl(
    remoteDataSource: checkinRemoteDataSource,
    localDataSource: checkinLocalDataSource,
    firebaseDataSource: attendanceFirebaseDataSource,
    eventRepository: eventRepository,
    sharedPreferences: sharedPreferences,
    connectivityService: connectivityService,
  );

  // Create GuestRepository after AttendanceFirebaseDataSource is initialized
  final guestRepository = GuestRepositoryImpl(
    remoteDataSource: guestRemoteDataSource,
    localDataSource: guestLocalDataSource,
    connectivityService: connectivityService,
    attendanceFirebaseDataSource: attendanceFirebaseDataSource,
  );

  // ============================================================================
  // Account Data Layer Initialization
  // ============================================================================
  final accountRemoteDataSource = AccountRemoteDataSourceImpl(
    client: httpClient,
    sharedPreferences: sharedPreferences,
  );

  final accountRepository = AccountRepositoryImpl(
    remoteDataSource: accountRemoteDataSource,
  );

  // ============================================================================
  // Domain Layer - Use Cases Initialization
  // ============================================================================
  // Auth UseCases
  final loginUser = LoginUser(authRepository);
  final registerUser = RegisterUser(authRepository);
  final checkAuthStatus = CheckAuthStatus(authRepository);
  final getCachedUser = GetCachedUser(authRepository);
  final logoutUser = LogoutUser(authRepository);

  // Event UseCases
  final getEvents = GetEvents(eventRepository);
  final getEventById = GetEventById(eventRepository);
  final createEvent = CreateEvent(eventRepository);
  final updateEvent = UpdateEvent(eventRepository);
  final deleteEvent = DeleteEvent(eventRepository);

  // Guest UseCases
  final getGuests = GetGuests(guestRepository);
  final getGuestsByUserId = GetGuestsByUserId(guestRepository);
  final getEventParticipants = GetEventParticipants(guestRepository);
  final getGuestById = GetGuestById(guestRepository);
  final createGuest = CreateGuest(guestRepository);
  final createGuestWithFace = CreateGuestWithFace(
    repository: guestRepository,
    faceRecognitionService: faceRecognitionService,
  );
  final updateGuest = UpdateGuest(guestRepository);
  final deleteGuest = DeleteGuest(guestRepository);
  final createEventGuest = CreateEventGuest(guestRepository);

  // QR Code Services and UseCases
  final qrCodeService = QrCodeService(
    client: httpClient,
    sharedPreferences: sharedPreferences,
    databaseHelper: databaseHelper,
    connectivityService: connectivityService,
  );
  final generateIndividualQr = GenerateIndividualQrUseCase(qrCodeService);
  final generateAllEventQrs = GenerateAllEventQrsUseCase(qrCodeService);

  // Category UseCases
  final getCategories = GetCategories(categoryRepository);

  // Checkin UseCases
  final scanQRCodeUseCase = ScanQRCodeUseCase(repository: checkinRepository);
  final manualCheckinUseCase = ManualCheckinUseCase(
    repository: checkinRepository,
  );
  final faceRecognitionCheckinUseCase = FaceRecognitionCheckinUseCase(
    repository: checkinRepository,
  );
  final searchParticipantsUseCase = SearchParticipantsUseCase(
    repository: checkinRepository,
  );
  final getAttendanceStreamUseCase = GetAttendanceStreamUseCase(
    checkinRepository,
  );

  // Account UseCases
  final getUserProfile = GetUserProfile(accountRepository);
  final updateUserProfile = UpdateUserProfile(repository: accountRepository);
  final changePassword = ChangePassword(repository: accountRepository);

  // ============================================================================
  // Report Data Layer Initialization
  // ============================================================================
  final reportRemoteDataSource = ReportRemoteDataSourceImpl();
  final reportLocalDataSource = ReportLocalDataSourceImpl(
    databaseHelper: databaseHelper,
  );
  final reportRepository = ReportRepositoryImpl(
    remoteDataSource: reportRemoteDataSource,
    localDataSource: reportLocalDataSource,
    connectivityService: connectivityService,
  );
  final getReports = GetReports(reportRepository);
  final getReportDetail = GetReportDetail(reportRepository);

  runApp(
    MultiRepositoryProvider(
      providers: [
        RepositoryProvider<GetAttendanceStreamUseCase>(
          create: (context) => getAttendanceStreamUseCase,
        ),
        RepositoryProvider<CheckinLocalDataSource>(
          create: (context) => checkinLocalDataSource,
        ),
        RepositoryProvider<ConnectivityService>(
          create: (context) => connectivityService,
        ),
        RepositoryProvider<GuestRepository>(
          create: (context) => guestRepository,
        ),
      ],
      child: MyApp(
        loginUser: loginUser,
        registerUser: registerUser,
        checkAuthStatus: checkAuthStatus,
        getCachedUser: getCachedUser,
        logoutUser: logoutUser,
        getEvents: getEvents,
        getEventById: getEventById,
        createEvent: createEvent,
        updateEvent: updateEvent,
        deleteEvent: deleteEvent,
        getGuests: getGuests,
        getGuestsByUserId: getGuestsByUserId,
        getEventParticipants: getEventParticipants,
        getGuestById: getGuestById,
        createGuest: createGuest,
        createGuestWithFace: createGuestWithFace,
        updateGuest: updateGuest,
        deleteGuest: deleteGuest,
        generateIndividualQr: generateIndividualQr,
        generateAllEventQrs: generateAllEventQrs,
        createEventGuest: createEventGuest,
        faceRecognitionService: faceRecognitionService,
        getCategories: getCategories,
        getReports: getReports,
        getReportDetail: getReportDetail,
        scanQRCodeUseCase: scanQRCodeUseCase,
        manualCheckinUseCase: manualCheckinUseCase,
        faceRecognitionCheckinUseCase: faceRecognitionCheckinUseCase,
        searchParticipantsUseCase: searchParticipantsUseCase,
        getAttendanceStreamUseCase: getAttendanceStreamUseCase,
        getUserProfile: getUserProfile,
        updateUserProfile: updateUserProfile,
        changePassword: changePassword,
        connectivityService: connectivityService,
        eventRepository: eventRepository, // Pass Repos to MyApp for SyncBloc
        guestRepository: guestRepository,
        checkinRepository: checkinRepository,
      ),
    ),
  );
}

/// Main application widget with dependency injection
/// Provides all use cases and repositories to the widget tree
class MyApp extends StatelessWidget {
  // Auth use cases
  final LoginUser loginUser;
  final RegisterUser registerUser;
  final CheckAuthStatus checkAuthStatus;
  final GetCachedUser getCachedUser;
  final LogoutUser logoutUser;
  // Event use cases
  final GetEvents getEvents;
  final GetEventById getEventById;
  final CreateEvent createEvent;
  final UpdateEvent updateEvent;
  final DeleteEvent deleteEvent;
  // Guest use cases and services
  final GetGuests getGuests;
  final GetGuestsByUserId getGuestsByUserId;
  final GetEventParticipants getEventParticipants;
  final GetGuestById getGuestById;
  final CreateGuest createGuest;
  final CreateGuestWithFace createGuestWithFace;
  final UpdateGuest updateGuest;
  final DeleteGuest deleteGuest;
  final GenerateIndividualQrUseCase generateIndividualQr;
  final GenerateAllEventQrsUseCase generateAllEventQrs;
  final CreateEventGuest createEventGuest;
  final FaceRecognitionService faceRecognitionService;
  // Category use cases
  final GetCategories getCategories;
  // Report use cases
  final GetReports getReports;
  final GetReportDetail getReportDetail;
  // Checkin use cases
  final ScanQRCodeUseCase scanQRCodeUseCase;
  final ManualCheckinUseCase manualCheckinUseCase;
  final FaceRecognitionCheckinUseCase faceRecognitionCheckinUseCase;
  final SearchParticipantsUseCase searchParticipantsUseCase;
  final GetAttendanceStreamUseCase getAttendanceStreamUseCase;
  // Account use cases
  final GetUserProfile getUserProfile;
  final UpdateUserProfile updateUserProfile;
  final ChangePassword changePassword;
  // Core services and repositories
  final ConnectivityService connectivityService;
  // Repositories for sync functionality
  final EventRepository eventRepository;
  final GuestRepository guestRepository;
  final CheckinRepository checkinRepository;

  const MyApp({
    super.key,
    required this.loginUser,
    required this.registerUser,
    required this.checkAuthStatus,
    required this.getCachedUser,
    required this.logoutUser,
    required this.getEvents,
    required this.getEventById,
    required this.createEvent,
    required this.updateEvent,
    required this.deleteEvent,
    required this.getGuests,
    required this.getGuestsByUserId,
    required this.getEventParticipants,
    required this.getGuestById,
    required this.createGuest,
    required this.createGuestWithFace,
    required this.updateGuest,
    required this.deleteGuest,
    required this.generateIndividualQr,
    required this.generateAllEventQrs,
    required this.createEventGuest,
    required this.faceRecognitionService,
    required this.getCategories,
    required this.getReports,
    required this.getReportDetail,
    required this.scanQRCodeUseCase,
    required this.manualCheckinUseCase,
    required this.faceRecognitionCheckinUseCase,
    required this.searchParticipantsUseCase,
    required this.getAttendanceStreamUseCase,
    required this.getUserProfile,
    required this.updateUserProfile,
    required this.changePassword,
    required this.connectivityService,
    required this.eventRepository,
    required this.guestRepository,
    required this.checkinRepository,
  });

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>(
          create: (context) => AuthBloc(
            loginUser: loginUser,
            registerUser: registerUser,
            checkAuthStatus: checkAuthStatus,
            getCachedUser: getCachedUser,
            logoutUser: logoutUser,
          )..add(AppStarted()),
        ),
        BlocProvider<EventBloc>(
          create: (context) => EventBloc(
            getEvents: getEvents,
            getEventById: getEventById,
            createEvent: createEvent,
            updateEvent: updateEvent,
            deleteEvent: deleteEvent,
          ),
        ),
        BlocProvider<GuestBloc>(
          create: (context) => GuestBloc(
            getGuests: getGuests,
            getGuestsByUserId: getGuestsByUserId,
            getEventParticipants: getEventParticipants,
            getGuestById: getGuestById,
            createGuest: createGuest,
            createGuestWithFace: createGuestWithFace,
            updateGuest: updateGuest,
            deleteGuest: deleteGuest,
            generateIndividualQr: generateIndividualQr,
            generateAllEventQrs: generateAllEventQrs,
            createEventGuest: createEventGuest,
            faceRecognitionService: faceRecognitionService,
          ),
        ),
        BlocProvider<ReportBloc>(
          create: (context) => ReportBloc(
            getReports: getReports,
            getReportDetail: getReportDetail,
          ),
        ),
        BlocProvider<CategoryBloc>(
          create: (context) => CategoryBloc(getCategories: getCategories),
        ),
        BlocProvider<CheckinBloc>(
          create: (context) => CheckinBloc(
            scanQRCodeUseCase: scanQRCodeUseCase,
            manualCheckinUseCase: manualCheckinUseCase,
            faceRecognitionCheckinUseCase: faceRecognitionCheckinUseCase,
            searchParticipantsUseCase: searchParticipantsUseCase,
            getAttendanceStreamUseCase: getAttendanceStreamUseCase,
          ),
        ),
        BlocProvider<AttendanceStatsBloc>(
          create: (context) {
            final localDataSource =
                RepositoryProvider.of<CheckinLocalDataSource>(context);
            final connectivity = RepositoryProvider.of<ConnectivityService>(
              context,
            );
            return AttendanceStatsBloc(
              getAttendanceStreamUseCase,
              localDataSource: localDataSource,
              connectivityService: connectivity,
            );
          },
        ),
        BlocProvider<AccountBloc>(
          create: (context) => AccountBloc(
            getUserProfile: getUserProfile,
            updateUserProfile: updateUserProfile,
            changePassword: changePassword,
          ),
        ),
        BlocProvider<ConnectivityBloc>(
          create: (context) =>
              ConnectivityBloc(connectivityService: connectivityService)
                ..add(ConnectivityStarted()),
        ),
        BlocProvider<SyncBloc>(
          create: (context) =>
              SyncBloc(
                eventRepository: eventRepository,
                guestRepository: guestRepository,
                checkinRepository: checkinRepository,
                connectivityService: connectivityService,
              )..add(
                SyncStarted(),
              ), // Start sync on app launch and listen for connectivity changes
        ),
      ],
      child: MaterialApp(
        title: 'EventPass Mobile',
        debugShowCheckedModeBanner: false,
        // MENGGUNAKAN TEMA BARU (WARNA & FONT SESUAI MOCKUP)
        theme: AppTheme.lightTheme,
        home: const AuthWrapper(),
      ),
    );
  }
}

/// Authentication wrapper that handles routing based on auth state
/// Navigates to login or main app based on authentication status
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) {
        // Clear cached data on logout
        if (state is AuthUnauthenticated) {
          context.read<EventBloc>().add(ClearEvents());
          context.read<ReportBloc>().add(ClearReports());
        }
      },
      child: BlocBuilder<AuthBloc, AuthState>(
        builder: (context, state) {
          if (state is AuthAuthenticated) {
            return MainNavigationWrapper();
          } else {
            return const LoginPage();
          }
        },
      ),
    );
  }
}
