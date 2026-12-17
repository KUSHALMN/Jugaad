import { describe, it, expect, vi, afterEach } from 'vitest';
import { render, screen, fireEvent, cleanup } from '@testing-library/react';
import '@testing-library/jest-dom/vitest';
import { LayoutDashboard, CheckSquare, ShieldAlert } from 'lucide-react';
import MobileNavDrawer from '../components/MobileNavDrawer';
import DisputesManager from '../components/DisputesManager';
import EnhancedKycAudit from '../components/EnhancedKycAudit';
import { getProfilePhoto } from '../utils/workerUtils';

vi.mock('../supabaseClient', () => ({
  supabase: {
    from: () => ({
      select: () => ({
        order: () => Promise.resolve({ data: [], error: null }),
      }),
    }),
  },
}));

afterEach(() => {
  cleanup();
});

describe('Jugaad Admin Console Components', () => {
  it('MobileNavDrawer renders all tabs and switches active tab', () => {
    const onSelectTab = vi.fn();
    const onClose = vi.fn();
    const tabs = [
      { id: 'Dashboard', label: 'Dashboard', icon: LayoutDashboard },
      { id: 'Jobs', label: 'Jobs', icon: CheckSquare },
      { id: 'Disputes', label: 'Disputes', icon: ShieldAlert },
    ];

    render(
      <MobileNavDrawer
        isOpen={true}
        tabs={tabs}
        activeTab="Dashboard"
        onSelectTab={onSelectTab}
        onClose={onClose}
      />
    );

    expect(screen.getByText('Admin Modules')).toBeInTheDocument();
    fireEvent.click(screen.getByText('Disputes'));
    expect(onSelectTab).toHaveBeenCalledWith('Disputes');
    expect(onClose).toHaveBeenCalled();
  });

  it('DisputesManager renders resolution presets and Export CSV action', () => {
    render(<DisputesManager />);
    expect(screen.getByText(/Export CSV/i)).toBeInTheDocument();
    expect(screen.getAllByText(/DISP-1042/i).length).toBeGreaterThan(0);
  });

  it('EnhancedKycAudit renders applicant queue and 90%+ Match filter', () => {
    render(<EnhancedKycAudit workers={[]} />);
    expect(screen.getByText(/90%\+ Match/i)).toBeInTheDocument();
    expect(screen.getAllByText(/Basavaraj S\. Patil/i).length).toBeGreaterThan(0);
  });

  it('getProfilePhoto prioritizes face_photo_url and EnhancedKycAudit shows Live Face ID badge', async () => {
    expect(
      getProfilePhoto({
        face_photo_url: 'https://cdn.example/live-face.jpg',
        avatar_url: 'https://cdn.example/old-avatar.jpg',
      })
    ).toBe('https://cdn.example/live-face.jpg');

    render(
      <EnhancedKycAudit
        pendingWorkers={[
          {
            id: 'w-face-1',
            name: 'Kiran Kumar',
            status: 'pending',
            approval_status: 'pending',
            work_category: 'Plumber',
            face_photo_url: 'https://cdn.example/live-face.jpg',
            face_verified: true,
            face_hash: 'abcdef1234567890abcdef1234567890abcdef1234567890abcdef1234567890',
          },
        ]}
      />
    );

    expect(await screen.findByText(/Live Face ID • abcdef12/i)).toBeInTheDocument();
  });
});
