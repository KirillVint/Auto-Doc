//
//  NewsBuilder.swift
//  AutoDoc
//
//  Created by Кирилл Винтюрин on 17.03.2026.
//
import UIKit

protocol NewsBuilding {
    func buildModul() -> UIViewController
}

struct NewsBuilder: NewsBuilding {
    func buildModul() -> UIViewController {
        let viewModel = NewsViewModel()
        let viewController = NewsViewController(viewModel: viewModel)
        
        return viewController
    }
}
