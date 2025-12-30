import { ShoppingCart, Package } from 'lucide-react';

export default function BookCard({ book, onAddToCart, disabled }) {
  return (
    <div className="bg-white rounded-lg shadow-md overflow-hidden hover:shadow-lg transition transform hover:-translate-y-1">
      <div className="aspect-[3/4] bg-gray-200 relative overflow-hidden">
        {book.cover_image_url ? (
          <img
            src={book.cover_image_url}
            alt={book.title}
            className="w-full h-full object-cover"
          />
        ) : (
          <div className="w-full h-full flex items-center justify-center">
            <Package size={64} className="text-gray-400" />
          </div>
        )}
        {book.stock === 0 && (
          <div className="absolute inset-0 bg-black bg-opacity-50 flex items-center justify-center">
            <span className="text-white font-bold text-lg">Out of Stock</span>
          </div>
        )}
      </div>

      <div className="p-4">
        <h3 className="font-bold text-lg mb-1 line-clamp-2">{book.title}</h3>
        <p className="text-sm text-gray-600 mb-2">{book.author}</p>

        {book.category && (
          <span className="inline-block px-2 py-1 bg-blue-100 text-blue-800 text-xs rounded mb-2">
            {book.category}
          </span>
        )}

        {book.description && (
          <p className="text-sm text-gray-700 mb-3 line-clamp-2">{book.description}</p>
        )}

        <div className="flex items-center justify-between mt-4">
          <div>
            <span className="text-2xl font-bold text-gray-900">${book.price.toFixed(2)}</span>
            <p className="text-xs text-gray-500">{book.stock} in stock</p>
          </div>

          <button
            onClick={() => onAddToCart(book.id)}
            disabled={disabled || book.stock === 0}
            className="flex items-center gap-2 px-4 py-2 bg-blue-600 text-white rounded-md hover:bg-blue-700 disabled:bg-gray-300 disabled:cursor-not-allowed transition"
          >
            <ShoppingCart size={18} />
            Add
          </button>
        </div>
      </div>
    </div>
  );
}
