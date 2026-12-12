//
//  Copyright RevenueCat Inc. All Rights Reserved.
//
//  Licensed under the MIT License (the "License");
//  you may not use this file except in compliance with the License.
//  You may obtain a copy of the License at
//
//      https://opensource.org/licenses/MIT
//
//  BasePurchasesTests.swift
//
//  Created by Nacho Soto on 5/25/22.

import Nimble
import StoreKit
import XCTest

@_spi(Internal) @testable import RevenueCat

class BasePurchasesTests: TestCase {

    private static let userDefaultsSuiteName = "TestDefaults"

    override func setUpWithError() throws {
        try super.setUpWithError()

        // Some tests rely on the level being at least `.debug`
        // Because unit tests can run in parallel, if a test needs to modify
        // this level it should be moved to `StoreKitUnitTests`, which runs serially.
        Purchases.logLevel = .verbose

        self.notificationCenter = MockNotificationCenter()
        self.purchasesDelegate = MockPurchasesDelegate()

        self.mockPaymentQueueWrapper = MockPaymentQueueWrapper()

        self.userDefaults = UserDefaults(suiteName: Self.userDefaultsSuiteName)
        self.clock = TestClock()
        self.systemInfo = MockSystemInfo(finishTransactions: true,
                                         storeKitVersion: self.storeKitVersion,
                                         clock: self.clock)
        self.deviceCache = MockDeviceCache(systemInfo: self.systemInfo,
                                           userDefaults: self.userDefaults)
        self.purchasedProductsFetcher = .init()
        if #available(iOS 15.0, tvOS 15.0, macOS 12.0, watchOS 8.0, *) {
            self.diagnosticsTracker = MockDiagnosticsTracker()
        } else {
            self.diagnosticsTracker = nil
        }

        self.mockProductsManager = MockProductsManager(diagnosticsTracker: self.diagnosticsTracker,
                                                       systemInfo: self.systemInfo,
                                                       requestTimeout: Configuration.storeKitRequestTimeoutDefault)
        self.mockOperationDispatcher = MockOperationDispatcher()
        self.identityManager = MockIdentityManager(mockAppUserID: Self.appUserID, mockDeviceCache: self.deviceCache)
        self.tokenManager = MockTokenManager()
        let platformInfo = Purchases.PlatformInfo(flavor: "iOS", version: "4.4.0")
        let systemInfoAttribution = MockSystemInfo(platformInfo: platformInfo, finishTransactions: true)
        self.attributionFetcher = MockAttributionFetcher(attributionFactory: MockAttributionTypeFactory(),
                                                         systemInfo: systemInfoAttribution)
        self.mockProductEntitlementMappingFetcher = MockProductEntitlementMappingFetcher()
        self.mockPurchasedProductsFetcher = MockPurchasedProductsFetcher()
        self.mockTransactionFetcher = MockStoreKit2TransactionFetcher()

        let httpClient = MockHTTPClient(systemInfo: self.systemInfo,
                                        eTagManager: MockETagManager(),
                                        tokenManager: MockTokenManager(),
                                        diagnosticsTracker: self.diagnosticsTracker)
        let config = BackendConfiguration(httpClient: httpClient,
                                          operationDispatcher: self.mockOperationDispatcher,
                                          operationQueue: MockBackend.QueueProvider.createQueue(for: .default),
                                          diagnosticsQueue: MockBackend.QueueProvider.createDiagnosticsQueue(),
                                          systemInfo: self.systemInfo,
                                          offlineCustomerInfoCreator: MockOfflineCustomerInfoCreator(),
                                          dateProvider: MockDateProvider(stubbedNow: MockBackend.referenceDate))
        self.backend = MockBackend(mockBackendConfig: config,
                                   attributionFetcher: self.attributionFetcher)
        self.subscriberAttributesManager = MockSubscriberAttributesManager(
            backend: self.backend,
            deviceCache: self.deviceCache,
            operationDispatcher: self.mockOperationDispatcher,
            attributionFetcher: self.attributionFetcher,
            attributionDataMigrator: AttributionDataMigrator(),
            deviceIdentifierCollectionMode: .automatic
        )
        self.attributionPoster = AttributionPoster(deviceCache: self.deviceCache,
                                                   currentUserProvider: self.identityManager,
                                                   backend: self.backend,
                                                   attributionFetcher: self.attributionFetcher,
                                                   subscriberAttributesManager: self.subscriberAttributesManager,
                                                   systemInfo: self.systemInfo)
        self.attribution = Attribution(subscriberAttributesManager: self.subscriberAttributesManager,
                                       currentUserProvider: self.identityManager,
                                       attributionPoster: self.attributionPoster,
                                       systemInfo: self.systemInfo)
        self.mockOfflineEntitlementsManager = MockOfflineEntitlementsManager()
        self.mockLocalTransactionMetadataStore = MockLocalTransactionMetadataStore()
        self.customerInfoManager = CustomerInfoManager(offlineEntitlementsManager: self.mockOfflineEntitlementsManager,
                                                       operationDispatcher: self.mockOperationDispatcher,
                                                       deviceCache: self.deviceCache,
                                                       backend: self.backend,
                                                       transactionFetcher: self.mockTransactionFetcher,
                                                       transactionPoster: self.transactionPoster,
                                                       systemInfo: self.systemInfo)
        self.customerInfoManager.currentUserProvider = self.identityManager
        self.mockOfferingsManager = MockOfferingsManager(deviceCache: self.deviceCache,
                                                         operationDispatcher: self.mockOperationDispatcher,
                                                         systemInfo: self.systemInfo,
                                                         backend: self.backend,
                                                         offeringsFactory: self.offeringsFactory,
                                                         productsManager: self.mockProductsManager,
                                                         diagnosticsTracker: self.diagnosticsTracker)
        self.mockManageSubsHelper = MockManageSubscriptionsHelper(systemInfo: self.systemInfo,
                                                                  customerInfoManager: self.customerInfoManager,
                                                                  currentUserProvider: self.identityManager)
        self.mockBeginRefundRequestHelper = MockBeginRefundRequestHelper(systemInfo: self.systemInfo,
                                                                         customerInfoManager: self.customerInfoManager,
                                                                         currentUserProvider: self.identityManager)
        self.mockStoreMessagesHelper = .init()
        self.mockWinBackOfferEligibilityCalculator = MockWinBackOfferEligibilityCalculator()
        self.storeKit2ProductPurchaser = StoreKit2ProductPurchaser(systemInfo: self.systemInfo)

        self.addTeardownBlock {
            weak var purchases = self.purchases
            weak var orchestrator = self.purchasesOrchestrator
            weak var deviceCache = self.deviceCache

            Purchases.clearSingleton()
            self.clearReferences()

            // Note: this captures the boolean to avoid race conditions when Nimble tries
            // to print the instances while they're being deallocated.
            expect { purchases == nil }
                .toEventually(beTrue(), description: "Purchases has leaked")
            expect { orchestrator == nil }
                .toEventually(beTrue(), description: "PurchasesOrchestrator has leaked")
            expect { deviceCache == nil }
                .toEventually(beTrue(), description: "DeviceCache has leaked")
        }
    }

    override func tearDown() {
        self.userDefaults.removePersistentDomain(forName: Self.userDefaultsSuiteName)

        super.tearDown()
    }

    var mockProductsManager: MockProductsManager!
    var purchasedProductsFetcher: MockPurchasedProductsFetcher!
    var backend: MockBackend!
    var mockPaymentQueueWrapper: MockPaymentQueueWrapper!
    var notificationCenter: MockNotificationCenter!
    var userDefaults: UserDefaults! = nil
    let offeringsFactory = MockOfferingsFactory()
    var deviceCache: MockDeviceCache!
    var subscriberAttributesManager: MockSubscriberAttributesManager!
    var attribution: Attribution!
    var identityManager: MockIdentityManager!
    var tokenManager: MockTokenManager!
    var clock: TestClock!
    var systemInfo: MockSystemInfo!
    var mockOperationDispatcher: MockOperationDispatcher!
    var attributionFetcher: MockAttributionFetcher!
    var attributionPoster: AttributionPoster!
    var customerInfoManager: CustomerInfoManager!
    var mockOfferingsManager: MockOfferingsManager!
    var mockOfflineEntitlementsManager: MockOfflineEntitlementsManager!
    var mockProductEntitlementMappingFetcher: MockProductEntitlementMappingFetcher!
    var mockPurchasedProductsFetcher: MockPurchasedProductsFetcher!
    var mockTransactionFetcher: MockStoreKit2TransactionFetcher!
    var purchasesOrchestrator: PurchasesOrchestrator!
    var groupEligibilityCache: SubscriptionGroupIntroEligibilityCache!
    var trialOrIntroPriceEligibilityChecker: MockTrialOrIntroPriceEligibilityChecker!
    var cachingTrialOrIntroPriceEligibilityChecker: MockCachingTrialOrIntroPriceEligibilityChecker!
    var mockManageSubsHelper: MockManageSubscriptionsHelper!
    var mockBeginRefundRequestHelper: MockBeginRefundRequestHelper!
    var mockStoreMessagesHelper: MockStoreMessagesHelper!
    var mockWinBackOfferEligibilityCalculator: MockWinBackOfferEligibilityCalculator!
    var storeKit2ProductPurchaser: StoreKit2ProductPurchaser!
    var diagnosticsTracker: DiagnosticsTrackerType?
    var mockLocalTransactionMetadataStore: MockLocalTransactionMetadataStore!
    var transactionMetadataSyncHelper: TransactionMetadataSyncHelper!

    @available(iOS 15.0, tvOS 15.0, macOS 12.0, watchOS 8.0, *)
    var mockDiagnosticsTracker: MockDiagnosticsTracker {
        get throws {
            return try XCTUnwrap(self.diagnosticsTracker as? MockDiagnosticsTracker)
        }
    }

    // swiftlint:disable:next weak_delegate
    var purchasesDelegate: MockPurchasesDelegate!

    var purchases: Purchases!

    private var paymentQueueWrapper: PaymentQueueWrapper {
        return self.mockPaymentQueueWrapper
    }

    private var transactionPoster: TransactionPoster {
        return .init(
            productsManager: self.mockProductsManager,
            transactionFetcher: self.mockTransactionFetcher,
            backend: self.backend,
            paymentQueueWrapper: self.paymentQueueWrapper,
            systemInfo: self.systemInfo,
            operationDispatcher: self.mockOperationDispatcher,
            localTransactionMetadataStore: self.mockLocalTransactionMetadataStore
        )
    }

    func setupPurchases(
        automaticCollection: Bool = false,
        withDelegate: Bool = true
    ) {
        self.identityManager.mockIsAnonymous = false

        self.initializePurchasesInstance(
            appUserId: self.identityManager.currentAppUserID,
            withDelegate: withDelegate
        )
    }

    func setupAnonPurchases() {
        self.identityManager.mockIsAnonymous = true
        self.initializePurchasesInstance(appUserId: nil)
    }

    func setUpPurchasesObserverModeOn() {
        self.systemInfo = MockSystemInfo(platformInfo: nil,
                                         finishTransactions: false,
                                         storeKitVersion: self.storeKitVersion,
                                         clock: self.clock)
        self.initializePurchasesInstance(appUserId: nil)
    }

    func initializePurchasesInstance(
        appUserId: String?,
        withDelegate: Bool = true,
        dateProvider: DateProvider = DateProvider(),
        currentConfiguration: Configuration? = nil
    ) {
        self.purchasesOrchestrator = PurchasesOrchestrator(
            productsManager: self.mockProductsManager,
            paymentQueueWrapper: self.paymentQueueWrapper,
            systemInfo: self.systemInfo,
            subscriberAttributes: self.attribution,
            operationDispatcher: self.mockOperationDispatcher,
            transactionFetcher: self.mockTransactionFetcher,
            customerInfoManager: self.customerInfoManager,
            backend: self.backend,
            transactionPoster: self.transactionPoster,
            currentUserProvider: self.identityManager,
            deviceCache: self.deviceCache,
            offeringsManager: self.mockOfferingsManager,
            manageSubscriptionsHelper: self.mockManageSubsHelper,
            beginRefundRequestHelper: self.mockBeginRefundRequestHelper,
            storeMessagesHelper: self.mockStoreMessagesHelper,
            diagnosticsTracker: self.diagnosticsTracker,
            winBackOfferEligibilityCalculator: self.mockWinBackOfferEligibilityCalculator,
            storeKit2ProductPurchaser: self.storeKit2ProductPurchaser,
            dateProvider: dateProvider
        )
        self.groupEligibilityCache = .init()
        self.trialOrIntroPriceEligibilityChecker = MockTrialOrIntroPriceEligibilityChecker(
            systemInfo: self.systemInfo,
            backend: self.backend,
            currentUserProvider: self.identityManager,
            operationDispatcher: self.mockOperationDispatcher,
            productsManager: self.mockProductsManager,
            diagnosticsTracker: self.diagnosticsTracker,
            groupEligibilityCache: self.groupEligibilityCache
        )
        self.cachingTrialOrIntroPriceEligibilityChecker = .init(checker: self.trialOrIntroPriceEligibilityChecker)
        let transactionMetadataSyncHelper = TransactionMetadataSyncHelper(
            customerInfoManager: self.customerInfoManager,
            attribution: self.attribution,
            currentUserProvider: self.identityManager,
            operationDispatcher: self.mockOperationDispatcher,
            transactionPoster: self.transactionPoster
        )
        self.transactionMetadataSyncHelper = transactionMetadataSyncHelper

        self.purchases = Purchases(appUserID: appUserId,
                                   attributionFetcher: self.attributionFetcher,
                                   attributionPoster: self.attributionPoster,
                                   backend: self.backend,
                                   paymentQueueWrapper: paymentQueueWrapper,
                                   userDefaults: self.userDefaults,
                                   notificationCenter: self.notificationCenter,
                                   systemInfo: self.systemInfo,
                                   offeringsFactory: self.offeringsFactory,
                                   deviceCache: self.deviceCache,
                                   identityManager: self.identityManager,
                                   tokenManager: self.tokenManager,
                                   subscriberAttributes: self.attribution,
                                   operationDispatcher: self.mockOperationDispatcher,
                                   customerInfoManager: self.customerInfoManager,
                                   productsManager: self.mockProductsManager,
                                   offeringsManager: self.mockOfferingsManager,
                                   offlineEntitlementsManager: self.mockOfflineEntitlementsManager,
                                   purchasesOrchestrator: self.purchasesOrchestrator,
                                   purchasedProductsFetcher: self.mockPurchasedProductsFetcher,
                                   trialOrIntroPriceEligibilityChecker: self.cachingTrialOrIntroPriceEligibilityChecker,
                                   storeMessagesHelper: self.mockStoreMessagesHelper,
                                   diagnosticsTracker: self.diagnosticsTracker,
                                   transactionMetadataSyncHelper: transactionMetadataSyncHelper,
                                   currentConfiguration: currentConfiguration)

        self.purchasesOrchestrator.delegate = self.purchases

        if withDelegate {
            self.purchases.delegate = self.purchasesDelegate
        }

        Purchases.setDefaultInstance(self.purchases)
    }

    var storeKitVersion: StoreKitVersion {
        // Even though the new default is StoreKit 2, most of the tests from this parent class
        // were written for SK1. Therefore we want to default to it being disabled.
        return .storeKit1
    }

}

extension BasePurchasesTests {

    static let appUserID = "app_user_id"

    static let emptyCustomerInfoData: [String: Any] = [
        "request_date": "2019-08-16T10:30:42Z",
        "subscriber": [
            "first_seen": "2019-07-17T00:05:54Z",
            "original_app_user_id": BasePurchasesTests.appUserID,
            "subscriptions": [:] as [String: Any],
            "other_purchases": [:] as [String: Any],
            "original_application_version": NSNull()
        ] as [String: Any]
    ]

}

extension BasePurchasesTests {

    final class MockOfferingsAPI: OfferingsAPI {

        var failOfferings = false
        var badOfferingsResponse = false
        var gotOfferings = 0

        override func getOfferings(appUserID: String,
                                   isAppBackgrounded: Bool,
                                   completion: @escaping OfferingsAPI.OfferingsResponseHandler) {
            self.gotOfferings += 1
            if self.failOfferings {
                completion(.failure(.unexpectedBackendResponse(.getOfferUnexpectedResponse)))
                return
            }
            if self.badOfferingsResponse {
                completion(.failure(.networkError(.decoding(CodableError.invalidJSONObject(value: [:]), Data()))))
                return
            }

            completion(.success(.init(contents: .mockContents, rawResponseData: nil)))
        }

        var postOfferForSigningCalled = false
        var postOfferForSigningPaymentDiscountResponse: Result<[String: Any], BackendError> = .success([:])

        override func post(offerIdForSigning offerIdentifier: String,
                           productIdentifier: String,
                           subscriptionGroup: String?,
                           receipt: EncodedAppleReceipt,
                           appUserID: String,
                           completion: @escaping OfferingsAPI.OfferSigningResponseHandler) {
            self.postOfferForSigningCalled = true

            completion(
                self.postOfferForSigningPaymentDiscountResponse.map {
                    (
                        // swiftlint:disable:next force_cast line_length
                        $0["signature"] as! String, $0["keyIdentifier"] as! String, $0["nonce"] as! UUID, $0["timestamp"] as! Int
                    )
                }
            )
        }

    }

    enum MockBackendOperation: String {
        case getCustomerInfo
        case postReceipt
        case postAttribution
    }

    final class MockBackend: Backend {

        static let referenceDate = Date(timeIntervalSinceReferenceDate: 700000000) // 2023-03-08 20:26:40

        /// Tracks the order in which backend methods are called.
        var callOrder: [MockBackendOperation] = []

        convenience init(mockBackendConfig backendConfig: BackendConfiguration,
                         attributionFetcher: AttributionFetcher) {
            let customer = CustomerAPI(backendConfig: backendConfig, attributionFetcher: attributionFetcher)
            let identity = IdentityAPI(backendConfig: backendConfig)
            let token = TokenAPI(backendConfig: backendConfig)
            let offerings = OfferingsAPI(backendConfig: backendConfig)
            let offlineEntitlements = OfflineEntitlementsAPI(backendConfig: backendConfig)
            let externalPurchaseTokenAPI = ExternalPurchaseTokenAPI(backendConfig: backendConfig)

            self.init(lanes: BackendLanes(configuration: backendConfig),
                      customerAPI: customer,
                      identityAPI: identity,
                      tokenAPI: token,
                      offeringsAPI: offerings,
                      offlineEntitlements: offlineEntitlements,
                      externalPurchaseTokenAPI: externalPurchaseTokenAPI)
        }

        var userID: String?
        var originalApplicationVersion: String?
        var originalPurchaseDate: Date?
        var getCustomerInfoCallCount = 0
        var overrideCustomerInfoResult: Result<CustomerInfo, BackendError> = .success(
            // swiftlint:disable:next force_try
            try! CustomerInfo(data: BasePurchasesTests.emptyCustomerInfoData)
        )

        override func getCustomerInfo(appUserID: String,
                                      isAppBackgrounded: Bool,
                                      allowComputingOffline: Bool,
                                      completion: @escaping CustomerAPI.CustomerInfoResponseHandler) {
            self.callOrder.append(.getCustomerInfo)
            self.getCustomerInfoCallCount += 1
            self.userID = appUserID

            let result = self.overrideCustomerInfoResult
            DispatchQueue.main.async {
                completion(result)
            }
        }

        var postReceiptDataCalled = false
        var postReceiptDataCallCount = 0
        var postedReceiptData: EncodedAppleReceipt?
        var postedIsRestore: Bool?
        var postedProductID: String?
        var postedPrice: Decimal?
        var postedPaymentMode: StoreProductDiscount.PaymentMode?
        var postedIntroPrice: Decimal?
        var postedCurrencyCode: String?
        var postedSubscriptionGroup: String?
        var postedDiscounts: [StoreProductDiscount]?
        var postedOfferingIdentifier: String?
        var postedObserverMode: Bool?
        var postedInitiationSource: PostReceiptSource.InitiationSource?
        var postReceiptResult: Result<CustomerInfo, BackendError>?
        var onPostReceipt: (() -> Void)?
        var postedAssociatedTransactionIds: [String?] = []

        override func post(receipt: EncodedAppleReceipt,
                           productData: ProductRequestData?,
                           transactionData: PurchasedTransactionData,
                           postReceiptSource: PostReceiptSource,
                           observerMode: Bool,
                           originalPurchaseCompletedBy: PurchasesAreCompletedBy?,
                           appTransaction: String? = nil,
                           associatedTransactionId: String? = nil,
                           sdkOriginated: Bool = false,
                           appUserID: String,
                           containsAttributionData: Bool = false,
                           completion: @escaping CustomerAPI.CustomerInfoResponseHandler) {
            self.callOrder.append(.postReceipt)
            self.postReceiptDataCalled = true
            self.postReceiptDataCallCount += 1
            self.userID = appUserID
            self.postedReceiptData = receipt
            self.postedIsRestore = postReceiptSource.isRestore
            self.postedAssociatedTransactionIds.append(associatedTransactionId)

            if let productData = productData {
                self.postedProductID = productData.productIdentifier
                self.postedPrice = productData.price

                self.postedPaymentMode = productData.paymentMode
                self.postedIntroPrice = productData.introPrice
                self.postedSubscriptionGroup = productData.subscriptionGroup

                self.postedCurrencyCode = productData.currencyCode
                self.postedDiscounts = productData.discounts
            }

            self.postedOfferingIdentifier = transactionData.presentedOfferingContext?.offeringIdentifier
            self.postedObserverMode = observerMode
            self.postedInitiationSource = postReceiptSource.initiationSource

            self.onPostReceipt?()
            completion(self.postReceiptResult ?? .failure(.missingAppUserID()))
        }

        var invokedPostAttributionData = false
        var invokedPostAttributionDataCount = 0
        var invokedPostAttributionDataParameters: (
            data: [String: Any]?,
            network: AttributionNetwork,
            appUserID: String?
        )?
        var invokedPostAttributionDataParametersList = [(data: [String: Any]?,
                                                         network: AttributionNetwork,
                                                         appUserID: String?)]()
        var stubbedPostAttributionDataCompletionResult: (BackendError?, Void)?

        override func post(attributionData: [String: Any],
                           network: AttributionNetwork,
                           appUserID: String,
                           completion: ((BackendError?) -> Void)? = nil) {
            self.callOrder.append(.postAttribution)
            self.invokedPostAttributionData = true
            self.invokedPostAttributionDataCount += 1
            self.invokedPostAttributionDataParameters = (attributionData, network, appUserID)
            self.invokedPostAttributionDataParametersList.append((attributionData, network, appUserID))
            if let result = stubbedPostAttributionDataCompletionResult {
                completion?(result.0)
            }
        }

        var invokedIsPurchaseAllowedByRestoreBehavior = false
        var invokedIsPurchaseAllowedByRestoreBehaviorCount = 0
        var invokedIsPurchaseAllowedByRestoreBehaviorParameters:
        (appUserID: String, transactionJWS: String, isAppBackgrounded: Bool)?
        var stubbedIsPurchaseAllowedByRestoreBehaviorResult:
        Result<IsPurchaseAllowedByRestoreBehaviorResponse, BackendError> = .failure(.missingAppUserID())

        override func isPurchaseAllowedByRestoreBehavior(
            appUserID: String,
            transactionJWS: String,
            isAppBackgrounded: Bool,
            completion: @escaping CustomerAPI.IsPurchaseAllowedByRestoreBehaviorResponseHandler
        ) {
            self.invokedIsPurchaseAllowedByRestoreBehavior = true
            self.invokedIsPurchaseAllowedByRestoreBehaviorCount += 1
            self.invokedIsPurchaseAllowedByRestoreBehaviorParameters = (
                appUserID,
                transactionJWS,
                isAppBackgrounded
            )

            completion(self.stubbedIsPurchaseAllowedByRestoreBehaviorResult)
        }
    }
}

extension BasePurchasesTests.MockBackend: @unchecked Sendable {}
extension BasePurchasesTests.MockOfferingsAPI: @unchecked Sendable {}

private extension BasePurchasesTests {

    func clearReferences() {
        self.mockOperationDispatcher = nil
        self.mockPaymentQueueWrapper = nil
        self.mockProductsManager = nil
        self.backend = nil
        self.attributionFetcher = nil
        self.purchasesDelegate.makeDeferredPurchase = nil
        self.purchasesDelegate = nil
        self.systemInfo = nil
        self.notificationCenter = nil
        self.subscriberAttributesManager = nil
        self.trialOrIntroPriceEligibilityChecker = nil
        self.cachingTrialOrIntroPriceEligibilityChecker = nil
        self.attributionPoster = nil
        self.attribution = nil
        self.customerInfoManager = nil
        self.identityManager = nil
        self.tokenManager = nil
        self.mockOfferingsManager = nil
        self.mockOfflineEntitlementsManager = nil
        self.mockPurchasedProductsFetcher = nil
        self.mockTransactionFetcher = nil
        self.mockManageSubsHelper = nil
        self.mockBeginRefundRequestHelper = nil
        self.purchasesOrchestrator = nil
        self.deviceCache = nil
        self.transactionMetadataSyncHelper = nil
        self.mockLocalTransactionMetadataStore = nil
        self.purchases = nil
    }

}
