import { useState } from 'react';
import { useQuery } from '@tanstack/react-query';
import { apiClient } from '../../core/api/client';

interface AgreementRecord {
  id: string;
  transactionId: string;
  versionNumber: number;
  status: string;
  paymentTerms?: string | null;
  deliveryTerms?: string | null;
  buyerAcceptedAt?: string | null;
  sellerAcceptedAt?: string | null;
  updatedAt?: string;
}

export function TransactionAgreementsPage() {
  const [transactionId, setTransactionId] = useState('');
  const [activeTxId, setActiveTxId] = useState('');

  const agreementQuery = useQuery({
    queryKey: ['admin-transaction-agreement', activeTxId],
    enabled: activeTxId.trim().length > 0,
    queryFn: () =>
      apiClient.get<AgreementRecord>(`/transactions/${activeTxId.trim()}/agreement`),
  });

  const agreement = agreementQuery.data;

  return (
    <div className="space-y-6 p-6">
      <div>
        <h1 className="text-2xl font-bold">Agreements Management</h1>
        <p className="text-sm text-slate-500">
          Inspect live transaction agreements, version history, and buyer/seller acceptance status.
        </p>
      </div>

      <form
        className="flex flex-wrap gap-3 rounded-xl border bg-white p-4 shadow-sm"
        onSubmit={(e) => {
          e.preventDefault();
          setActiveTxId(transactionId.trim());
        }}
      >
        <input
          type="text"
          value={transactionId}
          onChange={(e) => setTransactionId(e.target.value)}
          placeholder="Enter Transaction ID (UUID)..."
          className="min-w-[260px] flex-1 rounded-lg border px-3 py-2 text-sm"
        />
        <button
          type="submit"
          className="rounded-lg bg-indigo-600 px-4 py-2 text-sm font-medium text-white hover:bg-indigo-700"
        >
          Lookup Agreement
        </button>
      </form>

      {agreementQuery.isLoading && (
        <div className="rounded-xl border bg-white p-6 text-sm text-slate-500">
          Loading agreement details...
        </div>
      )}

      {agreementQuery.isError && (
        <div className="rounded-xl border border-rose-200 bg-rose-50 p-4 text-sm text-rose-700">
          Unable to load agreement for this transaction ID. Verify the UUID and permissions.
        </div>
      )}

      {!activeTxId && (
        <div className="rounded-xl border bg-white p-6 text-sm text-slate-500">
          Enter a Transaction ID above to inspect its live agreement, version, and acceptance status.
        </div>
      )}

      {agreement && (
        <div className="space-y-4 rounded-xl border bg-white p-5 shadow-sm">
          <div className="flex flex-wrap items-center justify-between gap-2">
            <div>
              <h2 className="text-lg font-semibold">Agreement v{agreement.versionNumber}</h2>
              <p className="text-xs text-slate-500">Transaction: {agreement.transactionId}</p>
            </div>
            <span className="rounded-full bg-indigo-50 px-3 py-1 text-xs font-semibold text-indigo-700">
              {agreement.status}
            </span>
          </div>

          <div className="grid gap-4 sm:grid-cols-2">
            <div className="rounded-lg bg-slate-50 p-3 text-sm">
              <p className="text-xs font-medium text-slate-500">Buyer Acceptance</p>
              <p className="mt-1 font-medium">
                {agreement.buyerAcceptedAt ? `Accepted (${agreement.buyerAcceptedAt})` : 'Pending'}
              </p>
            </div>
            <div className="rounded-lg bg-slate-50 p-3 text-sm">
              <p className="text-xs font-medium text-slate-500">Seller Acceptance</p>
              <p className="mt-1 font-medium">
                {agreement.sellerAcceptedAt ? `Accepted (${agreement.sellerAcceptedAt})` : 'Pending'}
              </p>
            </div>
          </div>

          {agreement.paymentTerms && (
            <div className="text-sm">
              <p className="text-xs font-medium text-slate-500">Payment Terms</p>
              <p className="mt-1">{agreement.paymentTerms}</p>
            </div>
          )}
          {agreement.deliveryTerms && (
            <div className="text-sm">
              <p className="text-xs font-medium text-slate-500">Delivery Terms</p>
              <p className="mt-1">{agreement.deliveryTerms}</p>
            </div>
          )}
        </div>
      )}
    </div>
  );
}
