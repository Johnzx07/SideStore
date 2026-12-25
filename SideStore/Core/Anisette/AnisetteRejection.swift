//
//  AnisetteRejection.swift
//  SideStore
//

import Foundation

/// Tells Apple's "I don't accept this anisette identity" errors apart from everything else
/// (no internet, wrong password, a server being down), so an identity is only ever replaced
/// when Apple actually rejected it.
///
/// Matches on the error's code and text because SideSign/AnisetteKit don't surface these
/// through one common type.
enum AnisetteRejection {
    /// "This action could not be completed due to possible environment mismatch."
    /// Returned by GrandSlam at sign-in, after the anisette data was fetched successfully.
    private static let identityRefusedCodes = [-29004]

    /// Returned while provisioning, i.e. while fetching the anisette data itself.
    private static let provisioningRejectedCodes = [-22410, -45063, -29003]

    static func isIdentityRefused(_ error: Error) -> Bool {
        contains(anyOf: identityRefusedCodes, in: error)
    }

    static func isProvisioningRejected(_ error: Error) -> Bool {
        contains(anyOf: provisioningRejectedCodes, in: error)
            || flattened(error).contains { text(of: $0).contains("PTM/TK endpoint returned HTTP 401") }
    }

    private static func contains(anyOf codes: [Int], in error: Error) -> Bool {
        flattened(error).contains { error in
            codes.contains((error as NSError).code) || codes.contains { mentions($0, in: text(of: error)) }
        }
    }

    /// Whole-number match, so -29004 is not found inside -290041 or inside a UUID.
    private static func mentions(_ code: Int, in text: String) -> Bool {
        text.range(of: "(?<![0-9A-Za-z])\(code)(?![0-9A-Za-z])", options: .regularExpression) != nil
    }

    private static func text(of error: Error) -> String {
        "\(error.localizedDescription)\n\(String(describing: error))"
    }

    /// The error followed by everything it wraps.
    private static func flattened(_ error: Error) -> [Error] {
        [error] + (error as NSError).underlyingErrors.flatMap(flattened)
    }
}
