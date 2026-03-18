import UIKit
import SnapKit

protocol NewsCellDelegate: AnyObject {
    func newsCellDidTapReadMore(_ cell: NewsCell)
}

final class NewsCell: UICollectionViewCell {

    // MARK: - Subviews

    private let cardBackgroundView: UIView = {
        let view = UIView()
        view.backgroundColor = .secondarySystemBackground
        view.layer.cornerRadius = 16
        view.layer.masksToBounds = true
        return view
    }()

    private let verticalStack: UIStackView = {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 8
        return stack
    }()

    private let titleImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        imageView.layer.cornerRadius = 16
        imageView.backgroundColor = .tertiarySystemFill
        return imageView
    }()

    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .headline)
        label.numberOfLines = 0
        return label
    }()

    private let dateLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .caption1)
        label.textColor = .secondaryLabel
        return label
    }()

    private let descriptionLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .subheadline)
        label.numberOfLines = 0
        label.textColor = .label
        return label
    }()

    private let readMoreButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("Читать далее", for: .normal)
        button.titleLabel?.font = .preferredFont(forTextStyle: .subheadline)
        button.tintColor = .systemRed
        button.contentHorizontalAlignment = .leading
        return button
    }()

    private let categoryLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .caption2)
        label.textColor = .secondaryLabel
        return label
    }()

    // MARK: - Properties

    weak var delegate: NewsCellDelegate?
    
    private let imageCache: ImageCaching
    private var currentImageURL: URL?
    private var imageLoadingTask: Task<Void, Never>?

    // MARK: - Init

    override init(frame: CGRect) {
        self.imageCache = ImageCache()
        super.init(frame: frame)
        contentView.backgroundColor = .clear
        readMoreButton.addTarget(
            self,
            action: #selector(handleReadMoreTap),
            for: .touchUpInside
        )
        
        addSubviews()
        addConstraints()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Configuration

    func configure(
        with item: NewsItem,
        isExpanded: Bool,
        dateFormatter: DateFormatter
    ) {
        titleLabel.text = item.title
        dateLabel.text = dateFormatter.string(from: item.publishedDate)
        descriptionLabel.text = item.description
        categoryLabel.text = item.categoryType
        setImageURL(item.titleImageUrl)

        // В свернутом состоянии описание скрыто полностью.
        // По нажатию "Читать полностью" — раскрываем и больше не сворачиваем.
        descriptionLabel.isHidden = !isExpanded
        readMoreButton.isHidden = isExpanded
        readMoreButton.setTitle("Читать полностью", for: .normal)
    }

    /// Устанавливает изображение обложки новости.
    func setImage(_ image: UIImage?) {
        titleImageView.image = image
    }
    
    func setImageURL(_ url: URL?) {
        imageLoadingTask?.cancel()
        imageLoadingTask = nil
        
        if currentImageURL != url {
            titleImageView.image = nil
        }
        currentImageURL = url
        
        guard let url = url else { return }

        imageLoadingTask = Task { [weak self] in
            do {
                let image = try await self?.imageCache.image(for: url)
                
                await MainActor.run { [weak self] in
                    guard self?.currentImageURL == url else { return }
                    self?.titleImageView.image = image
                }
            } catch {
            }
        }
    }

    override func prepareForReuse() {
        super.prepareForReuse()

        imageLoadingTask?.cancel()
        imageLoadingTask = nil
        
        currentImageURL = nil
        titleImageView.image = nil
    }

    // MARK: - Private
    
    private func addSubviews() {
        contentView.addSubview(cardBackgroundView)
        
        cardBackgroundView.addSubview(verticalStack)
        
        verticalStack.addArrangedSubview(titleImageView)
        verticalStack.addArrangedSubview(titleLabel)
        verticalStack.addArrangedSubview(dateLabel)
        verticalStack.addArrangedSubview(descriptionLabel)
        verticalStack.addArrangedSubview(readMoreButton)
        verticalStack.addArrangedSubview(categoryLabel)
    }
    
    private func addConstraints() {
        cardBackgroundView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        
        verticalStack.snp.makeConstraints { make in
            make.top.equalToSuperview().offset(16)
            make.leading.equalToSuperview().offset(16)
            make.trailing.equalToSuperview().inset(16)
            make.bottom.equalToSuperview().inset(16)
        }
        
        titleImageView.snp.makeConstraints { make in
            make.height.equalTo(titleImageView.snp.width).multipliedBy(0.6).priority(750)
        }
    }
    
    @objc
    private func handleReadMoreTap() {
        delegate?.newsCellDidTapReadMore(self)
    }
}

