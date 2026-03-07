//
//  PartListTableViewCell.swift
//  MobiBoss
//
//  Created by Moin Janjua on 04/02/2026.
//

import UIKit

class PartListTableViewCell: UITableViewCell {

    @IBOutlet weak var partNamelb: UILabel!
    @IBOutlet weak var shopNamelb: UILabel!
    @IBOutlet weak var purchaserlb: UILabel!
    @IBOutlet weak var datelb: UILabel!
    @IBOutlet weak var bgView: UIView!
    @IBOutlet weak var statusView: UIView!
    @IBOutlet weak var statuslb: UILabel!
    
    override func awakeFromNib() {
        super.awakeFromNib()
        addDropShadow(to: bgView)
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)

        // Configure the view for the selected state
    }

}
