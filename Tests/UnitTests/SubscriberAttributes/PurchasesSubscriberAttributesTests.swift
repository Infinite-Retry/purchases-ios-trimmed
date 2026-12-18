//
//  Copyright RevenueCat Inc. All Rights Reserved.
//
//  Licensed under the MIT License (the "License");
//  you may not use this file except in compliance with the License.
//  You may obtain a copy of the License at
//
//      https://opensource.org/licenses/MIT
//
// Created by RevenueCat on 3/01/20.
//

import Nimble
import StoreKit
import XCTest

@_spi(Internal) @testable import RevenueCat

class PurchasesSubscriberAttributesTests: TestCase {

    var mockProductsManager: MockProductsManager!
    let mockBackend = MockBackend()
    let mockPaymentQueueWrapper = MockPaymentQueueWrapper()
    let mockNotificationCenter = MockNotificationCenter()
    var userDefaults: UserDefaults! = nil
    let mockOfferingsFactory = MockOfferingsFactory()
    var mockDeviceCache: MockDeviceCache!
    var mockIdentityManager: MockIdentityManager!
    var mockSubscriberAttributesManager: MockSubscriberAttributesManager!
    var attribution: Attribution!
    var subscriberAttributeHeight: SubscriberAttribute!
    var subscriberAttributeWeight: SubscriberAttribute!
    var mockAttributes: [String: SubscriberAttribute]!
    var systemInfo: MockSystemInfo!
    var clock: TestClock!
    var mockOperationDispatcher: MockOperationDispatcher!
    var transactionPoster: TransactionPoster!

    // swiftlint:disable:next weak_delegate
    var purchasesDelegate = MockPurchasesDelegate()
    var customerInfoManager: CustomerInfoManager!
    let emptyCustomerInfoData: [String: Any] = [
        "request_date": "2019-08-16T10:30:42Z",
        "subscriber": [
            "first_seen": "2019-07-17T00:05:54Z",
            "original_app_user_id": "",
            "subscriptions": [:] as [String: Any],
            "other_purchases": [:] as [String: Any],
            "original_application_version": NSNull()
        ] as [String: Any]
    ]

    var mockOfferingsManager: MockOfferingsManager!
    var mockOfflineEntitlementsManager: MockOfflineEntitlementsManager!
    var mockPurchasedProductsFetcher: MockPurchasedProductsFetcher!
    var mockTransactionFetcher: MockStoreKit2TransactionFetcher!
    var mockManageSubsHelper: MockManageSubscriptionsHelper!
    var mockBeginRefundRequestHelper: MockBeginRefundRequestHelper!
    var mockStoreMessagesHelper: MockStoreMessagesHelper!
    var mockWinBackOfferEligibilityCalculator: MockWinBackOfferEligibilityCalculator!
    var storeKit2ProductPurchaser: StoreKit2ProductPurchaser!
    var userDefaultsSuiteName: String!

    var purchases: Purchases!
    var purchasesOrchestrator: PurchasesOrchestrator!

    override func setUpWithError() throws {
        try super.setUpWithError()

        self.userDefaultsSuiteName = "PurchasesSubscriberAttributesTests.\(self.name).\(UUID().uuidString)"
        self.userDefaults = UserDefaults(suiteName: self.userDefaultsSuiteName)
        self.userDefaults.removePersistentDomain(forName: self.userDefaultsSuiteName)
        self.clock = TestClock()
        self.systemInfo = MockSystemInfo(finishTransactions: true, clock: self.clock)

        self.mockDeviceCache = MockDeviceCache(systemInfo: self.systemInfo,
                                               userDefaults: self.userDefaults)

        self.subscriberAttributeHeight = SubscriberAttribute(withKey: "height",
                                                             value: "183")
        self.subscriberAttributeWeight = SubscriberAttribute(withKey: "weight",
                                                             value: "160")
        self.mockAttributes = [
            subscriberAttributeHeight.key: subscriberAttributeHeight,
            subscriberAttributeWeight.key: subscriberAttributeWeight
        ]
        self.mockOperationDispatcher = MockOperationDispatcher()
        self.mockProductsManager = MockProductsManager(diagnosticsTracker: nil,
                                                       systemInfo: systemInfo,
                                                       requestTimeout: Configuration.storeKitRequestTimeoutDefault)

        self.mockSubscriberAttributesManager = MockSubscriberAttributesManager(
            backend: self.mockBackend,
            deviceCache: self.mockDeviceCache,
            operationDispatcher: self.mockOperationDispatcher
        )
        self.mockIdentityManager = MockIdentityManager(mockAppUserID: "app_user", mockDeviceCache: self.mockDeviceCache)
        self.attribution = Attribution(subscriberAttributesManager: self.mockSubscriberAttributesManager,
                                       currentUserProvider: self.mockIdentityManager)
        self.mockOfflineEntitlementsManager = MockOfflineEntitlementsManager()
        self.mockPurchasedProductsFetcher = MockPurchasedProductsFetcher()
        self.mockTransactionFetcher = MockStoreKit2TransactionFetcher()

        self.transactionPoster = TransactionPoster(
            productsManager: self.mockProductsManager,
            transactionFetcher: self.mockTransactionFetcher,
            backend: self.mockBackend,
            paymentQueueWrapper: self.paymentQueueWrapper,
            systemInfo: self.systemInfo,
            operationDispatcher: self.mockOperationDispatcher,
            localTransactionMetadataStore: MockLocalTransactionMetadataStore()
        )

        self.customerInfoManager = CustomerInfoManager(offlineEntitlementsManager: self.mockOfflineEntitlementsManager,
                                                       operationDispatcher: self.mockOperationDispatcher,
                                                       deviceCache: self.mockDeviceCache,
                                                       backend: self.mockBackend,
                                                       transactionFetcher: MockStoreKit2TransactionFetcher(),
                                                       transactionPoster: self.transactionPoster,
                                                       systemInfo: self.systemInfo)
        self.mockOfferingsManager = MockOfferingsManager(deviceCache: mockDeviceCache,
                                                         operationDispatcher: mockOperationDispatcher,
                                                         systemInfo: systemInfo,
                                                         backend: mockBackend,
                                                         offeringsFactory: MockOfferingsFactory(),
                                                         productsManager: mockProductsManager,
                                                         diagnosticsTracker: nil)
        self.mockManageSubsHelper = MockManageSubscriptionsHelper(systemInfo: systemInfo,
                                                                  customerInfoManager: customerInfoManager,
                                                                  currentUserProvider: mockIdentityManager)
        self.mockBeginRefundRequestHelper = MockBeginRefundRequestHelper(systemInfo: systemInfo,
                                                                         customerInfoManager: customerInfoManager,
                                                                         currentUserProvider: mockIdentityManager)
        self.mockStoreMessagesHelper = .init()
        self.mockWinBackOfferEligibilityCalculator = MockWinBackOfferEligibilityCalculator()
        self.storeKit2ProductPurchaser = StoreKit2ProductPurchaser(systemInfo: systemInfo)
    }

    override func tearDown() {
        Purchases.clearSingleton()

        self.purchases?.delegate = nil
        self.purchases = nil
        self.purchasesOrchestrator = nil
        if let suiteName = self.userDefaultsSuiteName {
            self.userDefaults?.removePersistentDomain(forName: suiteName)
            self.userDefaults?.removeSuite(named: suiteName)
        }

        super.tearDown()
    }

    func setupPurchases(subscriberAttributes: Attribution? = nil, isAnonymous: Bool = false) {
        self.mockIdentityManager.mockIsAnonymous = isAnonymous
        let attributes = subscriberAttributes ?? self.attribution!

        let purchasesOrchestrator = PurchasesOrchestrator(
            productsManager: self.mockProductsManager,
            paymentQueueWrapper: self.paymentQueueWrapper,
            systemInfo: self.systemInfo,
            subscriberAttributes: attributes,
            operationDispatcher: self.mockOperationDispatcher,
            transactionFetcher: self.mockTransactionFetcher,
            customerInfoManager: self.customerInfoManager,
            backend: self.mockBackend,
            transactionPoster: self.transactionPoster,
            currentUserProvider: self.mockIdentityManager,
            deviceCache: self.mockDeviceCache,
            offeringsManager: self.mockOfferingsManager,
            manageSubscriptionsHelper: self.mockManageSubsHelper,
            beginRefundRequestHelper: self.mockBeginRefundRequestHelper,
            storeMessagesHelper: self.mockStoreMessagesHelper,
            diagnosticsTracker: nil,
            winBackOfferEligibilityCalculator: self.mockWinBackOfferEligibilityCalculator,
            storeKit2ProductPurchaser: self.storeKit2ProductPurchaser)
        let trialOrIntroductoryPriceEligibilityChecker = TrialOrIntroPriceEligibilityChecker(
            systemInfo: systemInfo,
            backend: mockBackend,
            currentUserProvider: mockIdentityManager,
            operationDispatcher: mockOperationDispatcher,
            productsManager: mockProductsManager,
            diagnosticsTracker: nil,
            groupEligibilityCache: .init()
        )
        let transactionMetadataSyncHelper = TransactionMetadataSyncHelper(
            customerInfoManager: customerInfoManager,
            attribution: attributes,
            currentUserProvider: mockIdentityManager,
            operationDispatcher: mockOperationDispatcher,
            transactionPoster: self.transactionPoster
        )
        purchases = Purchases(appUserID: mockIdentityManager.currentAppUserID,
                              backend: mockBackend,
                              paymentQueueWrapper: self.mockPaymentQueueWrapper,
                              userDefaults: .computeDefault(),
                              notificationCenter: mockNotificationCenter,
                              systemInfo: systemInfo,
                              offeringsFactory: mockOfferingsFactory,
                              deviceCache: mockDeviceCache,
                              identityManager: mockIdentityManager,
                              tokenManager: MockTokenManager(),
                              subscriberAttributes: attributes,
                              operationDispatcher: mockOperationDispatcher,
                              customerInfoManager: customerInfoManager,
                              productsManager: mockProductsManager,
                              offeringsManager: mockOfferingsManager,
                              offlineEntitlementsManager: mockOfflineEntitlementsManager,
                              purchasesOrchestrator: purchasesOrchestrator,
                              purchasedProductsFetcher: mockPurchasedProductsFetcher,
                              trialOrIntroPriceEligibilityChecker: .init(
                                checker: trialOrIntroductoryPriceEligibilityChecker
                              ),
                              storeMessagesHelper: self.mockStoreMessagesHelper,
                              diagnosticsTracker: nil,
                              transactionMetadataSyncHelper: transactionMetadataSyncHelper,
                              currentConfiguration: nil
        )
        purchasesOrchestrator.delegate = purchases
        self.purchasesOrchestrator = purchasesOrchestrator
        purchases!.delegate = purchasesDelegate
        Purchases.setDefaultInstance(purchases!)
    }

    private var paymentQueueWrapper: PaymentQueueWrapper {
        return self.mockPaymentQueueWrapper
    }

    // MARK: Notifications

    func testSubscribesToForegroundNotifications() {
        self.mockBackend.stubbedGetCustomerInfoResult = .success(.emptyInfo)
        setupPurchases()

        expect(self.mockNotificationCenter.observers).toNot(beEmpty())

        expect(self.mockNotificationCenter.observers).to(containElementSatisfying {
            $0.notificationName == SystemInfo.applicationWillEnterForegroundNotification
        })

        self.mockNotificationCenter.fireNotifications()
        expect(self.mockSubscriberAttributesManager.invokedSyncAttributesForAllUsersCount).toEventually(equal(2))
    }

    func testSubscribesToBackgroundNotifications() {
        self.mockBackend.stubbedGetCustomerInfoResult = .success(.emptyInfo)
        setupPurchases()

        expect(self.mockNotificationCenter.observers).toNot(beEmpty())

        expect(self.mockNotificationCenter.observers).to(containElementSatisfying {
            $0.notificationName == SystemInfo.applicationDidEnterBackgroundNotification
        })

        self.mockNotificationCenter.fireNotifications()
        expect(self.mockSubscriberAttributesManager.invokedSyncAttributesForAllUsersCount).toEventually(equal(2))
    }

    func testSubscriberAttributesSyncIsPerformedAfterCustomerInfoSync() throws {
        self.mockBackend.stubbedGetCustomerInfoResult = .success(.emptyInfo)

        self.setupPurchases()

        expect(self.mockBackend.invokedGetSubscriberDataCount).toEventually(equal(1))
        expect(self.mockDeviceCache.cacheCustomerInfoCount).toEventually(equal(1))
        expect(self.mockDeviceCache.cachedCustomerInfo.count) == 1
        expect(self.mockSubscriberAttributesManager.invokedSyncAttributesForAllUsersCount) == 0

        self.mockNotificationCenter.fireNotifications()

        expect(self.mockSubscriberAttributesManager.invokedSyncAttributesForAllUsersCount).toEventually(equal(2))
        expect(self.mockDeviceCache.cacheCustomerInfoCount) == 1
        expect(self.mockDeviceCache.cachedCustomerInfo.count) == 1
    }

    func testForegroundSyncsSubscriberAttributesImmediatelyWithCachedCustomerInfo() {
        self.mockBackend.stubbedGetCustomerInfoResult = .success(.emptyInfo)
        self.setupPurchases()

        expect(self.mockBackend.invokedGetSubscriberDataCount).toEventually(equal(1))
        expect(self.mockDeviceCache.cacheCustomerInfoCount).toEventually(equal(1))
        self.mockSubscriberAttributesManager.invokedSyncAttributesForAllUsersCount = 0

        self.mockNotificationCenter.fireApplicationWillEnterForegroundNotification()

        expect(self.mockSubscriberAttributesManager.invokedSyncAttributesForAllUsersCount).toEventually(equal(1))
        expect(self.mockBackend.invokedGetSubscriberDataCount) == 1
    }

    func testForegroundSyncsSubscriberAttributesAfterRefreshingStaleCachedCustomerInfo() {
        let customerInfoResponseGate = MockAsyncGate()
        self.mockBackend.stubbedGetCustomerInfoResult = .success(.emptyInfo)
        self.setupPurchases()

        expect(self.mockBackend.invokedGetSubscriberDataCount).toEventually(equal(1))
        expect(self.mockDeviceCache.cacheCustomerInfoCount).toEventually(equal(1))

        self.mockDeviceCache.stubbedIsCustomerInfoCacheStale = true
        self.mockBackend.deferredGetCustomerInfoCompletionGate.value = customerInfoResponseGate
        self.mockSubscriberAttributesManager.invokedSyncAttributesForAllUsersCount = 0

        self.mockNotificationCenter.fireApplicationWillEnterForegroundNotification()

        expect(self.mockBackend.invokedGetSubscriberDataCount).toEventually(equal(2))
        expect(self.mockSubscriberAttributesManager.invokedSyncAttributesForAllUsersCount) == 0

        customerInfoResponseGate.open()

        expect(self.mockBackend.completedGetCustomerInfoCount.value).toEventually(equal(2))
        expect(self.mockSubscriberAttributesManager.invokedSyncAttributesForAllUsersCount).toEventually(equal(1))
    }

    func testResigningActiveSyncsSubscriberAttributesImmediatelyWithCachedCustomerInfo() {
        self.mockBackend.stubbedGetCustomerInfoResult = .success(.emptyInfo)
        self.setupPurchases()

        expect(self.mockBackend.invokedGetSubscriberDataCount).toEventually(equal(1))
        expect(self.mockDeviceCache.cacheCustomerInfoCount).toEventually(equal(1))
        self.mockSubscriberAttributesManager.invokedSyncAttributesForAllUsersCount = 0

        self.mockNotificationCenter.fireApplicationWillResignActiveNotification()

        expect(self.mockSubscriberAttributesManager.invokedSyncAttributesForAllUsersCount).toEventually(equal(1))
        expect(self.mockBackend.invokedGetSubscriberDataCount) == 1
    }

    func testInitialAppStartDoesNotSyncSubscriberAttributesWhenCustomerInfoIsUnavailable() {
        self.setupPurchases()

        expect(self.mockBackend.invokedGetSubscriberDataCount).toEventually(equal(1))
        expect(self.mockDeviceCache.cachedCustomerInfo).to(beEmpty())
        expect(self.mockSubscriberAttributesManager.invokedSyncAttributesForAllUsersCount) == 0
    }

    func testColdBootForegroundNotificationDoesNotSyncSubscriberAttributesWhenCustomerInfoFetchFails() {
        let customerInfoResponseGate = MockAsyncGate()
        self.setupPurchases()
        expect(self.mockBackend.completedGetCustomerInfoCount.value).toEventually(equal(1))

        self.mockBackend.deferredGetCustomerInfoCompletionGate.value = customerInfoResponseGate
        self.mockSubscriberAttributesManager.invokedSyncAttributesForAllUsersCount = 0

        self.mockNotificationCenter.fireApplicationWillEnterForegroundNotification()

        expect(self.mockBackend.invokedGetSubscriberDataCount).toEventually(equal(2))
        expect(self.mockSubscriberAttributesManager.invokedSyncAttributesForAllUsersCount) == 0

        customerInfoResponseGate.open()

        expect(self.mockBackend.completedGetCustomerInfoCount.value).toEventually(equal(2))
        expect(self.mockSubscriberAttributesManager.invokedSyncAttributesForAllUsersCount) == 0
    }

    func testColdBootForegroundDefersSubscriberAttributesUntilInitialCustomerInfoCompletes() {
        let customerInfoResponseGate = MockAsyncGate()
        let subscriberAttributesManager = SubscriberAttributesManager(
            backend: self.mockBackend,
            deviceCache: self.mockDeviceCache,
            operationDispatcher: self.mockOperationDispatcher
        )
        let attribution = Attribution(
            subscriberAttributesManager: subscriberAttributesManager,
            currentUserProvider: self.mockIdentityManager
        )
        self.mockBackend.stubbedGetCustomerInfoResult = .success(.emptyInfo)
        self.mockBackend.deferredGetCustomerInfoCompletionGate.value = customerInfoResponseGate
        let attribute = SubscriberAttribute(withKey: "band", value: "The Doors")
        self.mockDeviceCache.stubbedUnsyncedAttributesForAllUsersResult = [
            "app_user": [attribute.key: attribute]
        ]

        self.setupPurchases(subscriberAttributes: attribution, isAnonymous: true)
        expect(self.mockBackend.invokedGetSubscriberDataCount).toEventually(equal(1))

        self.mockNotificationCenter.fireApplicationWillEnterForegroundNotification()

        expect(self.mockBackend.invokedGetSubscriberDataCount).toEventually(equal(2))
        expect(self.mockBackend.completedGetCustomerInfoCount.value) == 0
        expect(self.mockBackend.invokedPostSubscriberAttributesCount) == 0

        customerInfoResponseGate.open()

        expect(self.mockBackend.completedGetCustomerInfoCount.value).toEventually(equal(2))
        expect(self.mockDeviceCache.cacheCustomerInfoCount).toEventually(equal(2))
        expect(self.mockBackend.invokedPostSubscriberAttributesCount).toEventually(equal(1))
        expect(self.mockBackend.invokedPostSubscriberAttributesCount).toNever(beGreaterThan(1))
        let postedAttributes = self.mockBackend.invokedPostSubscriberAttributesParameters?.subscriberAttributes
        expect(postedAttributes?["band"]?.value) == "The Doors"
    }

    func testColdBootForegroundDoesNotSyncSubscriberAttributesAfterAppUserIDChanges() {
        let customerInfoResponseGate = MockAsyncGate()
        self.mockBackend.stubbedGetCustomerInfoResult = .success(.emptyInfo)
        self.mockBackend.deferredGetCustomerInfoCompletionGate.value = customerInfoResponseGate

        self.setupPurchases(isAnonymous: true)
        let originalAppUserID = self.purchases.appUserID
        expect(self.mockBackend.invokedGetSubscriberDataCount).toEventually(equal(1))

        self.mockNotificationCenter.fireApplicationWillEnterForegroundNotification()

        expect(self.mockBackend.invokedGetSubscriberDataCount).toEventually(equal(2))
        expect(self.mockBackend.invokedGetSubscriberDataParameters?.appUserID) == originalAppUserID
        expect(self.mockSubscriberAttributesManager.invokedSyncAttributesForAllUsersCount) == 0

        self.mockIdentityManager.mockIsAnonymous = false
        self.mockIdentityManager.mockAppUserID = "new_user"
        customerInfoResponseGate.open()

        expect(self.mockBackend.completedGetCustomerInfoCount.value).toEventually(equal(2))
        expect(self.mockDeviceCache.cacheCustomerInfoCount).toEventually(equal(2))
        expect(self.mockSubscriberAttributesManager.invokedSyncAttributesForAllUsersCount).toNever(beGreaterThan(0))
    }

    func testResigningActiveDoesNotFetchCustomerInfoOrSyncAttributesWhenCustomerInfoIsUnavailable() {
        self.setupPurchases()
        expect(self.mockBackend.completedGetCustomerInfoCount.value).toEventually(equal(1))

        self.mockSubscriberAttributesManager.invokedSyncAttributesForAllUsersCount = 0
        let customerInfoRequestCount = self.mockBackend.invokedGetSubscriberDataCount

        self.mockNotificationCenter.fireApplicationWillResignActiveNotification()

        expect(self.mockBackend.invokedGetSubscriberDataCount) == customerInfoRequestCount
        expect(self.mockSubscriberAttributesManager.invokedSyncAttributesForAllUsersCount) == 0
    }

    // MARK: Set attributes

    func testSetAttributesMakesRightCalls() {
        setupPurchases()

        Purchases.shared.attribution.setAttributes(["genre": "rock n' roll"])
        expect(self.mockSubscriberAttributesManager.invokedSetAttributesCount) == 1

        let invokedSetAttributesParameters = self.mockSubscriberAttributesManager.invokedSetAttributesParameters
        expect(invokedSetAttributesParameters?.attributes) == ["genre": "rock n' roll"]
        expect(invokedSetAttributesParameters?.appUserID) == mockIdentityManager.currentAppUserID
    }

    func testSetEmailMakesRightCalls() {
        setupPurchases()

        Purchases.shared.attribution.setEmail("ac.dc@rock.com")
        expect(self.mockSubscriberAttributesManager.invokedSetEmailCount) == 1
        expect(self.mockSubscriberAttributesManager.invokedSetEmailParameters?.email) == "ac.dc@rock.com"
        expect(self.mockSubscriberAttributesManager.invokedSetEmailParameters?.appUserID) == mockIdentityManager
            .currentAppUserID
    }

    func testSetPhoneNumberMakesRightCalls() {
        setupPurchases()

        Purchases.shared.attribution.setPhoneNumber("8561365841")
        expect(self.mockSubscriberAttributesManager.invokedSetPhoneNumberCount) == 1
        expect(self.mockSubscriberAttributesManager.invokedSetPhoneNumberParameters?.phoneNumber) == "8561365841"
        expect(self.mockSubscriberAttributesManager.invokedSetPhoneNumberParameters?.appUserID) == mockIdentityManager
            .currentAppUserID
    }

    func testSetAndClearEmail() {
        setupPurchases()
        purchases.attribution.setEmail("taquitos@revenuecat.com")
        purchases.attribution.setEmail(nil)
        expect(self.mockSubscriberAttributesManager.invokedSetEmailParametersList[0])
            .to(equal(("taquitos@revenuecat.com", purchases.appUserID)))
        expect(self.mockSubscriberAttributesManager.invokedSetEmailParametersList[1])
            .to(equal((nil, purchases.appUserID)))
    }

    func testSetAndClearPhone() {
        setupPurchases()
        purchases.attribution.setPhoneNumber("8000000000")
        purchases.attribution.setPhoneNumber(nil)
        expect(self.mockSubscriberAttributesManager.invokedSetPhoneNumberParametersList[0])
            .to(equal(("8000000000", purchases.appUserID)))
        expect(self.mockSubscriberAttributesManager.invokedSetPhoneNumberParametersList[1])
            .to(equal((nil, purchases.appUserID)))
    }

    func testSetAndClearDisplayName() {
        setupPurchases()
        purchases.attribution.setDisplayName("taquitos")
        purchases.attribution.setDisplayName(nil)
        expect(self.mockSubscriberAttributesManager.invokedSetDisplayNameParametersList[0])
            .to(equal(("taquitos", purchases.appUserID)))
        expect(self.mockSubscriberAttributesManager.invokedSetDisplayNameParametersList[1])
            .to(equal((nil, purchases.appUserID)))
    }

    func testSetAndClearPushToken() {
        setupPurchases()
        purchases.attribution.setPushToken("atoken".asData)
        purchases.attribution.setPushToken(nil)
        expect(self.mockSubscriberAttributesManager.invokedSetPushTokenParametersList[0])
            .to(equal(("atoken".asData, purchases.appUserID)))
        expect(self.mockSubscriberAttributesManager.invokedSetPushTokenParametersList[1])
            .to(equal((nil, purchases.appUserID)))
    }

    func testSetAndClearPushTokenString() {
        setupPurchases()
        purchases.attribution.setPushTokenString("atoken")
        purchases.attribution.setPushTokenString(nil)
        expect(self.mockSubscriberAttributesManager.invokedSetPushTokenStringParametersList[0])
            .to(equal(("atoken", purchases.appUserID)))
        expect(self.mockSubscriberAttributesManager.invokedSetPushTokenStringParametersList[1])
            .to(equal((nil, purchases.appUserID)))
    }

    func testSetDisplayNameMakesRightCalls() {
        setupPurchases()

        Purchases.shared.attribution.setDisplayName("Stevie Ray Vaughan")
        expect(self.mockSubscriberAttributesManager.invokedSetDisplayNameCount) == 1

        let invokedSetDisplayNameParameters = self.mockSubscriberAttributesManager.invokedSetDisplayNameParameters
        expect(invokedSetDisplayNameParameters?.displayName) == "Stevie Ray Vaughan"
        expect(invokedSetDisplayNameParameters?.appUserID) == mockIdentityManager
            .currentAppUserID
    }

    func testSetPushTokenMakesRightCalls() {
        setupPurchases()
        let tokenData = "ligai32g32ig".asData
        let tokenString = tokenData.asString

        Purchases.shared.attribution.setPushToken(tokenData)
        expect(self.mockSubscriberAttributesManager.invokedSetPushTokenCount) == 1

        let receivedPushToken = self.mockSubscriberAttributesManager.invokedSetPushTokenParameters!.pushToken!

        expect(receivedPushToken.asString) == tokenString
        expect(self.mockSubscriberAttributesManager.invokedSetPushTokenParameters?.appUserID) == mockIdentityManager
            .currentAppUserID
    }

    func testSetPushTokenStringMakesRightCalls() {
        setupPurchases()
        let tokenString = "ligai32g32ig"

        Purchases.shared.attribution.setPushTokenString(tokenString)
        expect(self.mockSubscriberAttributesManager.invokedSetPushTokenStringCount) == 1

        let receivedPushToken = self.mockSubscriberAttributesManager.invokedSetPushTokenStringParameters!.pushToken!

        expect(receivedPushToken) == tokenString
        expect(self.mockSubscriberAttributesManager.invokedSetPushTokenStringParameters?.appUserID) ==
        mockIdentityManager.currentAppUserID
    }

    // MARK: Post receipt with attributes

    func testPostReceiptMarksSubscriberAttributesSyncedIfBackendSuccessful() async throws {
        try AvailabilityChecks.iOS15APIAvailableOrSkipTest()

        setupPurchases()
        mockSubscriberAttributesManager.stubbedUnsyncedAttributesByKeyResult = mockAttributes
        self.mockBackend.stubbedPostReceiptResult = .success(try XCTUnwrap(CustomerInfo(testData: emptyCustomerInfoData)))

        let transaction = MockStoreTransaction(productIdentifier: "com.product.id1")
        try await self.deliverPurchasedTransaction(transaction)

        expect(self.mockBackend.invokedPostReceiptData).to(beTrue())
        await expect(transaction.finishInvoked).toEventually(beTrue())
        await expect(self.mockSubscriberAttributesManager.invokedMarkAttributes).toEventually(beTrue())
        expect(self.mockSubscriberAttributesManager.invokedMarkAttributesParameters?.syncedAttributes) == mockAttributes
        expect(self.mockSubscriberAttributesManager.invokedMarkAttributesParameters?.appUserID) ==
        self.mockIdentityManager.currentAppUserID
    }

    func testPostReceiptMarksSubscriberAttributesSyncedIfBackendSuccessfullySynced() async throws {
        try AvailabilityChecks.iOS15APIAvailableOrSkipTest()

        setupPurchases()
        mockSubscriberAttributesManager.stubbedUnsyncedAttributesByKeyResult = mockAttributes
        self.mockBackend.stubbedPostReceiptResult = .failure(
            .networkError(.errorResponse(
                .init(code: .invalidAPIKey,
                      originalCode: BackendErrorCode.invalidAPIKey.rawValue,
                      message: "Invalid credentials"),
                400
            ))
        )

        try? await self.deliverPurchasedTransaction(MockStoreTransaction(productIdentifier: "com.product.id1"))

        expect(self.mockBackend.invokedPostReceiptData).to(beTrue())
        await expect(self.mockSubscriberAttributesManager.invokedMarkAttributes).toEventually(beTrue())
        expect(self.mockSubscriberAttributesManager.invokedMarkAttributesParameters?.syncedAttributes) == mockAttributes
        expect(self.mockSubscriberAttributesManager.invokedMarkAttributesParameters?.appUserID) ==
        mockIdentityManager.currentAppUserID
    }

    func testPostReceiptDoesntMarkSubscriberAttributesSyncedIfBackendNotSuccessfullySynced() async throws {
        try AvailabilityChecks.iOS15APIAvailableOrSkipTest()

        setupPurchases()
        mockSubscriberAttributesManager.stubbedUnsyncedAttributesByKeyResult = mockAttributes
        self.mockBackend.stubbedPostReceiptResult = .failure(
            .networkError(.errorResponse(
                .init(code: .internalServerError,
                      originalCode: BackendErrorCode.internalServerError.rawValue,
                      message: "Error",
                      attributeErrors: [:]),
                .internalServerError)
            )
        )

        try? await self.deliverPurchasedTransaction(MockStoreTransaction(productIdentifier: "com.product.id1"))

        expect(self.mockBackend.invokedPostReceiptData).to(beTrue())
        expect(self.mockSubscriberAttributesManager.invokedMarkAttributes) == false
    }

    @available(iOS 15.0, tvOS 15.0, macOS 12.0, watchOS 8.0, *)
    private func deliverPurchasedTransaction(_ transaction: MockStoreTransaction) async throws {
        try await self.purchasesOrchestrator.storeKit2TransactionListener(
            StoreKit2TransactionListener(delegate: nil, diagnosticsTracker: nil),
            updatedTransaction: transaction
        )
    }

    // MARK: - attributesForCurrentUser

    func testAttributesForCurrentUserIsEmptyWhenNothingIsStored() {
        expect(self.attribution.attributesForCurrentUser).to(beEmpty())
    }

    func testAttributesForCurrentUserExposesKeyValueAndLastUpdatedDate() throws {
        let setTime = Date(timeIntervalSince1970: 1_600_000_000)
        let stored = SubscriberAttribute(withKey: "$email", value: "user@example.com", isSynced: true, setTime: setTime)
        self.mockDeviceCache.merge(subscriberAttributes: [stored.key: stored],
                                   appUserID: self.mockIdentityManager.currentAppUserID)

        let attributes = self.attribution.attributesForCurrentUser

        expect(attributes).to(haveCount(1))
        let attribute = try XCTUnwrap(attributes.first)
        expect(attribute.key) == "$email"
        expect(attribute.value) == "user@example.com"
        expect(attribute.lastUpdatedDate) == setTime
    }

    func testAttributesForCurrentUserIncludesSyncedAndUnsyncedAttributes() {
        let synced = SubscriberAttribute(withKey: "band", value: "Rush", isSynced: true, setTime: Date())
        let unsynced = SubscriberAttribute(withKey: "song", value: "YYZ", isSynced: false, setTime: Date())
        self.mockDeviceCache.merge(subscriberAttributes: [synced.key: synced, unsynced.key: unsynced],
                                   appUserID: self.mockIdentityManager.currentAppUserID)

        let values = Dictionary(uniqueKeysWithValues: self.attribution.attributesForCurrentUser.map {
            ($0.key, $0.value)
        })

        expect(values) == ["band": "Rush", "song": "YYZ"]
    }

    func testAttributesForCurrentUserExcludesOtherUsersAttributes() {
        let mine = SubscriberAttribute(withKey: "band", value: "Rush", isSynced: true, setTime: Date())
        let theirs = SubscriberAttribute(withKey: "song", value: "YYZ", isSynced: true, setTime: Date())
        self.mockDeviceCache.merge(subscriberAttributes: [mine.key: mine],
                                   appUserID: self.mockIdentityManager.currentAppUserID)
        self.mockDeviceCache.merge(subscriberAttributes: [theirs.key: theirs], appUserID: "another_user")

        expect(self.attribution.attributesForCurrentUser.map(\.key)) == ["band"]
    }

    func testAttributesForCurrentUserFollowsCurrentAppUserID() {
        let first = SubscriberAttribute(withKey: "band", value: "Rush", isSynced: true, setTime: Date())
        let second = SubscriberAttribute(withKey: "band", value: "Yes", isSynced: true, setTime: Date())
        self.mockDeviceCache.merge(subscriberAttributes: [first.key: first], appUserID: "first_user")
        self.mockDeviceCache.merge(subscriberAttributes: [second.key: second], appUserID: "second_user")

        self.mockIdentityManager.mockAppUserID = "first_user"
        expect(self.attribution.attributesForCurrentUser.map(\.value)) == ["Rush"]

        self.mockIdentityManager.mockAppUserID = "second_user"
        expect(self.attribution.attributesForCurrentUser.map(\.value)) == ["Yes"]
    }

    func testAttributesForCurrentUserExcludesSyncedAttributesWithBlankValues() {
        let present = SubscriberAttribute(withKey: "band", value: "Rush", isSynced: true, setTime: Date())
        let deleted = SubscriberAttribute(withKey: "$email", value: nil, isSynced: true, setTime: Date())
        self.mockDeviceCache.merge(subscriberAttributes: [present.key: present, deleted.key: deleted],
                                   appUserID: self.mockIdentityManager.currentAppUserID)

        expect(self.attribution.attributesForCurrentUser.map(\.key)) == ["band"]
    }

    func testAttributesForCurrentUserExcludesUnsyncedAttributesWithBlankValues() {
        let present = SubscriberAttribute(withKey: "band", value: "Rush", isSynced: false, setTime: Date())
        let deleted = SubscriberAttribute(withKey: "$email", value: "", isSynced: false, setTime: Date())
        self.mockDeviceCache.merge(subscriberAttributes: [present.key: present, deleted.key: deleted],
                                   appUserID: self.mockIdentityManager.currentAppUserID)

        expect(self.attribution.attributesForCurrentUser.map(\.key)) == ["band"]
    }

    func testAttributesForCurrentUserIsEmptyWhenAllValuesAreBlank() {
        let deleted = SubscriberAttribute(withKey: "$email", value: nil, isSynced: true, setTime: Date())
        self.mockDeviceCache.merge(subscriberAttributes: [deleted.key: deleted],
                                   appUserID: self.mockIdentityManager.currentAppUserID)

        expect(self.attribution.attributesForCurrentUser).to(beEmpty())
    }

    func testAttributesForCurrentUserExcludesAttributeDeletedLocallyAfterBeingSynced() {
        let original = SubscriberAttribute(withKey: "$email",
                                           value: "user@example.com",
                                           isSynced: true,
                                           setTime: Date(timeIntervalSince1970: 1_600_000_000))
        let cleared = SubscriberAttribute(withKey: "$email",
                                          value: nil,
                                          isSynced: false,
                                          setTime: Date(timeIntervalSince1970: 1_600_000_060))
        let appUserID = self.mockIdentityManager.currentAppUserID
        self.mockDeviceCache.merge(subscriberAttributes: [original.key: original], appUserID: appUserID)
        expect(self.attribution.attributesForCurrentUser.map(\.key)) == ["$email"]

        self.mockDeviceCache.merge(subscriberAttributes: [cleared.key: cleared], appUserID: appUserID)

        expect(self.attribution.attributesForCurrentUser).to(beEmpty())
    }

    func testAttributesForCurrentUserExcludesNullValuesFromCustomerInfo() throws {
        let appUserID = self.mockIdentityManager.currentAppUserID
        let info = try CustomerInfo(data: [
            "request_date": "2019-08-16T10:30:42Z",
            "subscriber": [
                "first_seen": "2019-07-17T00:05:54Z",
                "original_app_user_id": appUserID,
                "subscriptions": [:] as [String: Any],
                "other_purchases": [:] as [String: Any],
                "original_application_version": NSNull(),
                "subscriber_attributes": [
                    "band": ["value": "Rush", "updated_at_ms": 1_600_000_000_000] as [String: Any],
                    "$email": ["value": NSNull(), "updated_at_ms": 1_600_000_000_000] as [String: Any]
                ]
            ] as [String: Any]
        ])

        self.customerInfoManager.cache(customerInfo: info, appUserID: appUserID)

        expect(self.attribution.attributesForCurrentUser.map(\.key)) == ["band"]
    }

}
