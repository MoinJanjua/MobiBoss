//
//  LocalProductsTableViewCell.swift
//  MobiBoss
//
//  Created by Moin Janjua on 25/02/2026.
//

import UIKit

class LocalProductsTableViewCell: UITableViewCell {

    @IBOutlet weak var shopNamelb: UILabel!
    @IBOutlet weak var partPricelb: UILabel!
   @IBOutlet weak var ProductNamelb: UILabel!
    @IBOutlet weak var statuslb: UILabel!
    
    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
        
        
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)

        // Configure the view for the selected state
    }

}
