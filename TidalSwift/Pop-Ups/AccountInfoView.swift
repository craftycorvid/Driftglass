//
//  AccountInfoView.swift
//  TidalSwift
//
//  Created by Melvin Gundlach on 04.11.19.
//  Copyright © 2019 Melvin Gundlach. All rights reserved.
//

import SwiftUI
import TidalSwiftLib

struct AccountInfoView: View {
	let session: Session
	@State private var user: User?
	@State private var subscription: Subscription?
	
	@State private var loadingState: LoadingState = .loading
	
	var body: some View {
		VStack(alignment: .leading, spacing: 24) {
			if loadingState == .successful, let user, let subscription {
				HStack(spacing: 16) {
					if let pictureUrl = user.pictureUrl(session: session, resolution: 210) {
						AsyncImage(url: pictureUrl)
							.frame(width: 64, height: 64)
							.clipShape(.circle)
							.accessibilityHidden(true)
					}
					InfoSheetTitle(title: user.username)
						.lineLimit(1)
						.minimumScaleFactor(0.5)
				}
				section("User") {
					InfoField("ID", String(user.id))
					InfoField("Username", user.username)
					InfoField("First Name", user.firstName)
					InfoField("Last Name", user.lastName)
					InfoField("E-Mail", user.email)
					InfoField("Country Code", user.countryCode)
					InfoField("Account Created", DateFormatter.dateOnly.string(from: user.created))
					InfoField("Newsletter active", user.newsletter)
					InfoField("EULA accepted", user.acceptedEULA)
					InfoField("Gender", user.gender)
					InfoField("Date of Birth", user.dateOfBirth.map { DateFormatter.dateOnly.string(from: $0) })
					if let facebookUid = user.facebookUid {
						InfoField("Facebook User ID", String(facebookUid))
					}
				}
				section("Subscription") {
					InfoField("Valid until", DateFormatter.dateOnly.string(from: subscription.validUntil))
					InfoField("Status", subscription.status)
					InfoField("Subscription Type", subscription.subscription.type)
					InfoField("Offline Grace Period", "\(subscription.subscription.offlineGracePeriod)")
					InfoField("Highest possible Audio Quality", subscription.highestSoundQuality)
					InfoField("Premium Access", subscription.premiumAccess)
					InfoField("Can get Trial", subscription.canGetTrial)
					InfoField("Payment Type", subscription.paymentType)
				}
			} else {
				InfoSheetTitle(title: "Account")
				if loadingState == .loading {
					FullscreenLoadingSpinner(.loading)
				} else {
					Text("Cannot access user or subscription info")
						.foregroundStyle(.secondaryText)
				}
			}
		}
		.task {
			var tUser: User?
			let tSubscription: Subscription?
			
			if let userId = session.userId {
				tUser = await session.user(userId: userId)
			}
			tSubscription = await session.subscriptionInfo()
			
			if tUser != nil && tSubscription != nil {
				user = tUser
				subscription = tSubscription
				loadingState = .successful
			} else {
				loadingState = .error
			}
		}
	}
	
	private func section(_ title: String, @ViewBuilder fields: () -> some View) -> some View {
		VStack(alignment: .leading, spacing: 12) {
			Text(title)
				.font(.title2.bold())
				.accessibilityAddTraits(.isHeader)
			InfoGrid {
				fields()
			}
		}
	}
}
