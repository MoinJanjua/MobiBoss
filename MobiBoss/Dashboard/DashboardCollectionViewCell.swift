//
//  DashboardCollectionViewCell.swift
//  MobiBoss
//
//  Created by Moin Janjua on 03/02/2026.
//

import UIKit

class DashboardCollectionViewCell: UICollectionViewCell {
    
    @IBOutlet weak var iconImageView: UIImageView!
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var curveView: UIView!
    
    
    override func awakeFromNib() {
        super.awakeFromNib()
      
        curveView.layer.cornerRadius = 15
            
        // Set up shadow properties
          layer.shadowColor = UIColor.black.cgColor
          layer.shadowOffset = CGSize(width: 0, height: 2)
          layer.shadowOpacity = 0.3
          layer.shadowRadius = 4.0
          layer.masksToBounds = false
          contentView.alpha = 1.5 // Adjust opacity as needed

    }
}
