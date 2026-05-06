//
//  RepaireJobTableViewCell.swift
//  MobiBoss
//
//  Created by Moin Janjua on 06/02/2026.
//

import UIKit

class RepaireJobTableViewCell: UITableViewCell {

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
        
       // datelb.textColor = .secondaryLabel
       // deviceModellb.textColor = .darkGray
    }
}
