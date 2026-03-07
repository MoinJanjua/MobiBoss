//
//  AboutUSViewController.swift
//  MobiBoss
//
//  Created by Moin Janjua on 14/02/2026.
//

import UIKit

class AboutUSViewController: UIViewController {
    
    @IBOutlet weak var feedbackTV:UITextView!
    @IBOutlet weak var userimg:UIView!
    
    override func viewDidLoad() {
        super.viewDidLoad()
        feedbackTV.layer.borderWidth = 1.0
        feedbackTV.layer.borderColor = UIColor.white.cgColor
        feedbackTV.layer.cornerRadius = 10.0
        feedbackTV.clipsToBounds = true
        feedbackTV.backgroundColor = .black
        addDropShadow(to: userimg)
        feedbackTV.textAlignment = .right
        feedbackTV.semanticContentAttribute = .forceRightToLeft
        feedbackTV.isEditable = false
        feedbackTV.isScrollEnabled = true
        // Do any additional setup after loading the view.
    }
    
    
    @IBAction func backbtnPressed(_ sender:UIButton)
    {
        self.dismiss(animated: true)
    }
}
