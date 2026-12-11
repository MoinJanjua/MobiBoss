//
//  LumSumHistoryTableViewCell.swift
//  MobiBoss
//
//  Created by Moin Janjua on 28/02/2026.
//

import UIKit

class LumSumHistoryTableViewCell: UITableViewCell {

    @IBOutlet weak var amountlb: UILabel!
    @IBOutlet weak var datelb: UILabel!
    @IBOutlet weak var commentslb: UILabel!
    @IBOutlet weak var ownAmountAtTimelb: UILabel!
    @IBOutlet weak var balanceAmountlb: UILabel!
    @IBOutlet weak var bgview: UIView!
    
    
    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)

        // Configure the view for the selected state
    }

}
