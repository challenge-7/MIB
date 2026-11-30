//
//  Fontes.swift
//  MIB
//
//  Created by Mariana Fracaroli Lopes on 30/11/26.
//

import SwiftUI

extension Font {


    static func codecRegular(size: CGFloat) -> Font {
        .custom("CodecColdTrial-Regular", size: size)
    }

    static func codecBold(size: CGFloat) -> Font {
        .custom("CodecColdTrial-Bold", size: size)
    }

    static func codecExtraBold(size: CGFloat) -> Font {
        .custom("CodecColdTrial-ExtraBold", size: size)
    }

    static func soraRegular(size: CGFloat) -> Font {
        .custom("Sora-Regular", size: size)
    }

    static func soraMedium(size: CGFloat) -> Font {
        .custom("Sora-Medium", size: size)
    }

    static func soraSemiBold(size: CGFloat) -> Font {
        .custom("Sora-SemiBold", size: size)
    }

    static func soraBold(size: CGFloat) -> Font {
        .custom("Sora-Bold", size: size)
    }
}
