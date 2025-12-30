import { ShoppingCart, BookOpen, User, LogOut, Settings } from 'lucide-react';
import { useAuth } from '../../contexts/AuthContext.jsx';

export default function Header({
  onAuthClick,
  onCartClick,
  onAdminClick,
  onOrdersClick,
  cartItemCount,
}) {
  const { user, profile, signOut, isAdmin } = useAuth();

  return (
    <header className="bg-white shadow-sm sticky top-0 z-40">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="flex items-center justify-between h-16">
          <div className="flex items-center gap-2">
            <BookOpen className="text-blue-600" size={32} />
            <h1 className="text-2xl font-bold text-gray-900">BookStore</h1>
          </div>

          <div className="flex items-center gap-4">
            {user ? (
              <>
                <div className="hidden sm:block text-sm text-gray-700">
                  Welcome, {profile?.full_name}
                </div>

                <button
                  onClick={onOrdersClick}
                  className="flex items-center gap-2 px-3 py-2 rounded-md hover:bg-gray-100 transition"
                >
                  <User size={20} />
                  <span className="hidden sm:inline">Orders</span>
                </button>

                {isAdmin && (
                  <button
                    onClick={onAdminClick}
                    className="flex items-center gap-2 px-3 py-2 rounded-md bg-gray-900 text-white hover:bg-gray-800 transition"
                  >
                    <Settings size={20} />
                    <span className="hidden sm:inline">Admin</span>
                  </button>
                )}

                <button
                  onClick={onCartClick}
                  className="relative flex items-center gap-2 px-3 py-2 rounded-md hover:bg-gray-100 transition"
                >
                  <ShoppingCart size={20} />
                  {cartItemCount > 0 && (
                    <span className="absolute -top-1 -right-1 bg-blue-600 text-white text-xs rounded-full w-5 h-5 flex items-center justify-center">
                      {cartItemCount}
                    </span>
                  )}
                </button>

                <button
                  onClick={signOut}
                  className="flex items-center gap-2 px-3 py-2 rounded-md hover:bg-gray-100 transition"
                >
                  <LogOut size={20} />
                </button>
              </>
            ) : (
              <button
                onClick={onAuthClick}
                className="px-4 py-2 bg-blue-600 text-white rounded-md hover:bg-blue-700 transition"
              >
                Sign In
              </button>
            )}
          </div>
        </div>
      </div>
    </header>
  );
}
