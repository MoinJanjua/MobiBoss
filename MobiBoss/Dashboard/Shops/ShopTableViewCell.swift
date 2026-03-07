//
//  ShopTableViewCell.swift
//  MobiBoss
//
//  Created by Moin Janjua on 15/02/2026.
//

import UIKit

class ShopTableViewCell: UITableViewCell {

    @IBOutlet weak var customerName: UILabel!
    @IBOutlet weak var shopName: UILabel!
    @IBOutlet weak var datelb: UILabel!
    @IBOutlet weak var contactlb: UILabel!
    @IBOutlet weak var bgView: UIView!
    @IBOutlet weak var deletebtn: UIButton!
    
    var onDeleteTapped: (() -> Void)?
    
    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)

        // Configure the view for the selected state
    }

    @IBAction func deleteAction(_ sender: UIButton) {
            // Trigger the closure when the button is pressed
            onDeleteTapped?()
        }
    
}
