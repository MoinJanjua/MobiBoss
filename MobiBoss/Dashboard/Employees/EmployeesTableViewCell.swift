//
//  EmployeesTableViewCell.swift
//  MobiBoss
//
//  Created by Moin Janjua on 03/02/2026.
//

import UIKit

class EmployeesTableViewCell: UITableViewCell {
    
    @IBOutlet weak var namelb: UILabel!
    @IBOutlet weak var employeType: UILabel!
    @IBOutlet weak var tasklb: UILabel!
    @IBOutlet weak var bgView: UIView!

    override func awakeFromNib() {
        super.awakeFromNib()
        // Give the cell a professional iOS card look
        addDropShadow(to: bgView)
        self.backgroundColor = .clear
        namelb.font = UIFont.boldSystemFont(ofSize: 18)
        employeType.font = UIFont.systemFont(ofSize: 14, weight: .medium)
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)

        // Configure the view for the selected state
    }

}
