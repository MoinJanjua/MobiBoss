//
//  ReportsTableViewCell.swift
//  MobiBoss
//
//  Created by Moin Janjua on 09/02/2026.
//

import UIKit

class ReportsTableViewCell: UITableViewCell {

    @IBOutlet weak var repairNamelb: UILabel!
    @IBOutlet weak var customerName: UILabel!
    @IBOutlet weak var datelb: UILabel!
    @IBOutlet weak var amountlb: UILabel!
    @IBOutlet weak var bgView: UIView!
    
    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)

        // Configure the view for the selected state
    }

}
