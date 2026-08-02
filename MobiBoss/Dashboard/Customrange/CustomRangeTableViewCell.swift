//
//  CustomRangeTableViewCell.swift
//  MobiBoss
//
//  Created by Moin Janjua on 13/06/2026.
//

import UIKit

class CustomRangeTableViewCell: UITableViewCell {

    
    @IBOutlet weak var repaireBylb: UILabel!
    @IBOutlet weak var datelb: UILabel!
    @IBOutlet weak var bgView: UIView!
    @IBOutlet weak var productCost: UILabel!
    @IBOutlet weak var labourCostlb: UILabel!
    @IBOutlet weak var statuslb: UILabel!
    @IBOutlet weak var deviceNamelb: UILabel!
    @IBOutlet weak var StatusView: UIView!
    
    override func awakeFromNib() {
        super.awakeFromNib()
        addDropShadow(to: bgView)
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)

        // Configure the view for the selected state
    }

}
